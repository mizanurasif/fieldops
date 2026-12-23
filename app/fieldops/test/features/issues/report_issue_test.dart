import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/issues/issue_list_screen.dart';
import 'package:fieldops/features/issues/report_issue_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_dashboards.dart';

/// Answers like the API, without a network. Records every request.
class _FakeApi implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final issues = <Map<String, dynamic>>[];
  bool failPost = false;

  RequestOptions get post => requests.singleWhere((r) => r.method == 'POST');
  bool get posted => requests.any((r) => r.method == 'POST');

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == '/tasks') {
      return _json({
        'data': [_task('t1', 'Fix pump', 'PENDING')],
      });
    }
    if (options.method == 'POST') {
      if (failPost) {
        return _json({'statusCode': 400, 'message': 'Bad task'}, 400);
      }
      final issue = {
        ...options.data as Map<String, dynamic>,
        'id': 'i1',
        'status': 'OPEN',
        'reportedById': 'user-1',
        'reportedBy': {'id': 'user-1', 'name': 'Test User'},
      };
      issues.add(issue);
      return _json(issue, 201);
    }
    return _json({'data': issues});
  }

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _task(String id, String title, String status) => {
  'id': id,
  'title': title,
  'status': status,
  'priority': 'HIGH',
  'dueAt': '2100-01-01T00:00:00.000Z',
  'assigneeId': 'user-1',
  'assignee': {'id': 'user-1', 'name': 'Test User'},
  'createdById': 'm1',
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-01T00:00:00.000Z',
};

void main() {
  late _FakeApi api;
  setUp(() => api = _FakeApi());

  Future<void> pump(WidgetTester tester, {Role role = Role.employee}) async {
    // A phone-sized screen, to catch overflows. Not for managers: their
    // dashboard's pie chart overflows here with the wide test font.
    if (role == Role.employee) {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => FakeAuthController(startUser: testUser(role)),
          ),
          dioProvider.overrideWithValue(Dio()..httpClientAdapter = api),
          ...fakeDashboardOverrides,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> openForm(WidgetTester tester) async {
    await pump(tester);
    await tapText(tester, 'Report an issue');
    expect(find.byType(ReportIssueScreen), findsOneWidget);
  }

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      ' Broken gate ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description'),
      'The gate lock is jammed.',
    );
    await tapText(tester, 'Category');
    await tapText(tester, 'Access');
    await tapText(tester, 'Severity');
    await tapText(tester, 'High');
  }

  testWidgets('an empty form shows errors and sends nothing', (tester) async {
    await openForm(tester);
    await tapText(tester, 'Submit issue');

    expect(find.text('Use at least 3 characters'), findsOneWidget);
    expect(find.text('Use at least 10 characters'), findsOneWidget);
    expect(find.text('Choose one'), findsNWidgets(2));
    expect(api.posted, isFalse);
  });

  testWidgets('submitting posts the issue and shows it in the list', (
    tester,
  ) async {
    await openForm(tester);
    final taskRequest = api.requests.singleWhere((r) => r.path == '/tasks');
    expect(taskRequest.queryParameters['status'], 'PENDING,IN_PROGRESS');

    await fillForm(tester);
    await tapText(tester, 'None');
    await tapText(tester, 'Fix pump · Pending');
    await tapText(tester, 'Submit issue');

    expect(api.post.path, '/issues');
    expect(api.post.data, {
      'title': 'Broken gate',
      'description': 'The gate lock is jammed.',
      'category': 'ACCESS',
      'severity': 'HIGH',
      'taskId': 't1',
    });
    expect(find.byType(ReportIssueScreen), findsNothing);
    expect(find.byType(IssueListScreen), findsOneWidget);
    expect(find.text('Broken gate'), findsOneWidget);
  });

  testWidgets('a failed submit keeps the form and shows the error', (
    tester,
  ) async {
    api.failPost = true;
    await openForm(tester);
    await fillForm(tester);
    await tapText(tester, 'Submit issue');

    expect(api.post.data, isNot(contains('taskId')));
    expect(find.byType(ReportIssueScreen), findsOneWidget);
    expect(find.text('Bad task'), findsOneWidget);
  });

  testWidgets('the Issues tab button opens the form', (tester) async {
    await pump(tester);
    await tapText(tester, 'Issues');
    await tapText(tester, 'Report issue');

    expect(find.byType(ReportIssueScreen), findsOneWidget);
  });

  testWidgets('each option asks the API for its own issues', (tester) async {
    await pump(tester);
    await tapText(tester, 'Issues');
    Map<String, dynamic> lastFilters() =>
        Map.of(api.requests.last.queryParameters)..remove('limit');
    expect(api.requests.last.path, '/issues');
    expect(lastFilters(), isEmpty);

    await tapText(tester, 'Reported by me');
    expect(lastFilters(), {'reportedById': 'user-1'});

    await tapText(tester, 'Assigned to me');
    expect(lastFilters(), {'assigneeId': 'user-1'});
  });

  testWidgets('managers have no report button', (tester) async {
    await pump(tester, role: Role.manager);
    await tapText(tester, 'Issues');

    expect(find.byType(IssueListScreen), findsOneWidget);
    expect(find.text('Report issue'), findsNothing);
  });
}

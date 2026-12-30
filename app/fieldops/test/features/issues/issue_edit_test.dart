import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/issues/issue_details_screen.dart';
import 'package:fieldops/features/issues/report_issue_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_dashboards.dart';

/// One issue that PATCH really changes, like on the API.
class _FakeApi implements HttpClientAdapter {
  RequestOptions? patch;
  bool failPatch = false;

  Map<String, dynamic> issue = {
    'id': 'i1',
    'title': 'Broken gate',
    'description': 'The gate lock is jammed.',
    'category': 'ACCESS',
    'severity': 'HIGH',
    'status': 'OPEN',
    'reportedById': 'e1',
    'reportedBy': {'id': 'e1', 'name': 'Rahim'},
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'PATCH') {
      patch = options;
      if (failPatch) {
        return _json({'statusCode': 400, 'message': 'Bad issue'}, 400);
      }
      issue = {...issue, ...options.data as Map<String, dynamic>};
    }
    if (options.path == '/issues') {
      return _json({
        'data': [issue],
      });
    }
    return _json(issue);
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

void main() {
  late _FakeApi api;
  setUp(() => api = _FakeApi());

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> openIssue(WidgetTester tester, Role role) async {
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
    await tapText(tester, 'Issues');
    await tapText(tester, 'Broken gate');
    expect(find.byType(IssueDetailsScreen), findsOneWidget);
  }

  Future<void> openForm(WidgetTester tester, Role role) async {
    await openIssue(tester, role);
    await tester.tap(find.byTooltip('Edit issue'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportIssueScreen), findsOneWidget);
  }

  testWidgets('a manager edits an issue and sees the new version', (
    tester,
  ) async {
    await openForm(tester, Role.manager);
    // The form starts with the issue's values.
    expect(find.text('The gate lock is jammed.'), findsOneWidget);
    expect(find.text('Access'), findsOneWidget);
    expect(find.text('Link to a task (optional)'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      ' Broken door ',
    );
    await tapText(tester, 'High');
    await tapText(tester, 'Low');
    await tapText(tester, 'Save changes');

    // No status, assignee or task: those must stay as they are.
    expect(api.patch!.path, '/issues/i1');
    expect(api.patch!.data, {
      'title': 'Broken door',
      'description': 'The gate lock is jammed.',
      'category': 'ACCESS',
      'severity': 'LOW',
    });
    expect(find.byType(ReportIssueScreen), findsNothing);
    expect(find.byType(IssueDetailsScreen), findsOneWidget);
    expect(find.text('Broken door'), findsOneWidget);
    expect(find.text('Issue updated'), findsOneWidget);

    // The list behind it was refreshed too.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Broken door'), findsOneWidget);
    expect(find.text('Broken gate'), findsNothing);
  });

  testWidgets('employees can edit an issue they reported', (tester) async {
    api.issue['reportedById'] = 'user-1'; // The logged-in user.
    await openForm(tester, Role.employee);
    await tapText(tester, 'Save changes');

    expect(api.patch!.path, '/issues/i1');
    expect(find.byType(IssueDetailsScreen), findsOneWidget);
  });

  testWidgets("employees can't edit someone else's issue", (tester) async {
    api.issue['assigneeId'] = 'user-1'; // Assigned to them, but not theirs.
    await openIssue(tester, Role.employee);

    expect(find.byTooltip('Edit issue'), findsNothing);
  });

  testWidgets('a failed save keeps the form and shows the error', (
    tester,
  ) async {
    api.failPatch = true;
    await openForm(tester, Role.manager);
    await tapText(tester, 'Save changes');

    expect(find.byType(ReportIssueScreen), findsOneWidget);
    expect(find.text('Bad issue'), findsOneWidget);
  });
}

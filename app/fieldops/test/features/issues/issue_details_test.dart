import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/issues/issue_details_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_dashboards.dart';

const _names = {'user-1': 'Test User', 'e1': 'Rahim', 'e2': 'Sara'};

/// One issue that PATCH really changes, like on the API.
class _FakeApi implements HttpClientAdapter {
  final patches = <Object?>[];
  bool failPatch = false;
  String status = 'OPEN';
  String? assigneeId;
  String? resolvedById;

  Map<String, dynamic>? _person(String? id) =>
      id == null ? null : {'id': id, 'name': _names[id]};

  Map<String, dynamic> get _issue => {
    'id': 'i1',
    'title': 'Broken gate',
    'description': 'The gate lock is jammed.',
    'category': 'ACCESS',
    'severity': 'HIGH',
    'status': status,
    'reportedById': 'e1',
    'reportedBy': _person('e1'),
    'assigneeId': assigneeId,
    'assignee': _person(assigneeId),
    'resolvedById': resolvedById,
    'resolvedBy': _person(resolvedById),
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'PATCH') {
      if (failPatch) {
        return _json({'statusCode': 403, 'message': 'Not allowed'}, 403);
      }
      final body = options.data as Map<String, dynamic>;
      patches.add(body);
      status = body['status'] as String? ?? status;
      assigneeId = body['assigneeId'] as String? ?? assigneeId;
      if (status == 'RESOLVED') resolvedById = 'user-1';
    }
    return switch (options.path) {
      '/issues' => _json({
        'data': [_issue],
      }),
      '/users' => _json({
        'data': [_user('e2', isActive: true), _user('e1', isActive: false)],
      }),
      _ => _json(_issue),
    };
  }

  Map<String, dynamic> _user(String id, {required bool isActive}) => {
    'id': id,
    'name': _names[id],
    'email': '$id@fieldops.test',
    'role': 'EMPLOYEE',
    'isActive': isActive,
  };

  ResponseBody _json(Object body, [int code = 200]) => ResponseBody.fromString(
    jsonEncode(body),
    code,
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

  /// Logs in, then taps the issue in the Issues tab.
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

  Finder button(String text) => find.ancestor(
    of: find.text(text),
    matching: find.bySubtype<ButtonStyleButton>(),
  );
  bool isEnabled(WidgetTester tester, String text) =>
      tester.widget<ButtonStyleButton>(button(text)).enabled;

  testWidgets('a manager acknowledges, assigns and resolves', (tester) async {
    await openIssue(tester, Role.manager);
    expect(isEnabled(tester, 'Acknowledge'), isTrue);
    expect(isEnabled(tester, 'Resolve'), isFalse);
    expect(find.text('Assign'), findsNothing);

    await tapText(tester, 'Acknowledge');
    expect(isEnabled(tester, 'Acknowledge'), isFalse);
    expect(isEnabled(tester, 'Resolve'), isTrue);

    await tapText(tester, 'Assign');
    expect(find.text('Me (Test User)'), findsOneWidget);
    await tapText(tester, 'Sara');
    expect(find.text('Who will solve this?'), findsNothing);
    expect(find.text('Change'), findsOneWidget);

    await tapText(tester, 'Resolve');
    expect(isEnabled(tester, 'Resolve'), isFalse);
    expect(find.text('Resolved by'), findsOneWidget);
    expect(api.patches, [
      {'status': 'ACKNOWLEDGED'},
      {'assigneeId': 'e2'},
      {'status': 'RESOLVED'},
    ]);
  });

  testWidgets('a manager can assign themselves, not inactive employees', (
    tester,
  ) async {
    api.status = 'ACKNOWLEDGED';
    await openIssue(tester, Role.manager);
    await tapText(tester, 'Assign');
    // Rahim is inactive: only the "Reported by" row behind the sheet has him.
    expect(find.widgetWithText(ListTile, 'Rahim'), findsNothing);

    await tapText(tester, 'Me (Test User)');
    expect(api.patches, [
      {'assigneeId': 'user-1'},
    ]);
  });

  testWidgets('the assigned employee can only resolve', (tester) async {
    api
      ..status = 'ACKNOWLEDGED'
      ..assigneeId = 'user-1';
    await openIssue(tester, Role.employee);
    expect(button('Acknowledge'), findsNothing);
    expect(find.text('Change'), findsNothing);

    await tapText(tester, 'Resolve');
    expect(api.patches, [
      {'status': 'RESOLVED'},
    ]);
  });

  testWidgets('an employee who is not assigned has no buttons', (tester) async {
    await openIssue(tester, Role.employee);

    expect(button('Acknowledge'), findsNothing);
    expect(button('Resolve'), findsNothing);
  });

  testWidgets('a failed change shows the error and keeps the state', (
    tester,
  ) async {
    api.failPatch = true;
    await openIssue(tester, Role.manager);
    await tapText(tester, 'Acknowledge');

    expect(find.text('Not allowed'), findsOneWidget);
    expect(isEnabled(tester, 'Acknowledge'), isTrue);
  });
}

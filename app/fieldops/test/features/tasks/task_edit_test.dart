import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/tasks/task_add_screen.dart';
import 'package:fieldops/features/tasks/task_details_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_dashboards.dart';

/// Answers like the API, without a network. Holds one task: overdue, and
/// assigned to Karim, who is no longer an active employee.
class _FakeApi implements HttpClientAdapter {
  RequestOptions? patch;
  bool failPatch = false;

  Map<String, dynamic> task = {
    'id': 't1',
    'title': 'Fix pump',
    'description': 'Old text',
    'status': 'PENDING',
    'priority': 'HIGH',
    'dueAt': '2020-01-01T09:00:00.000Z',
    'locationName': 'Station 3',
    'assigneeId': 'karim',
    'assignee': {'id': 'karim', 'name': 'Karim'},
    'createdById': 'm1',
    'createdAt': '2020-01-01T00:00:00.000Z',
    'updatedAt': '2020-01-01T00:00:00.000Z',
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
        return _json({'statusCode': 400, 'message': 'Bad task'}, 400);
      }
      final data = options.data as Map<String, dynamic>;
      task = {
        ...task,
        ...data,
        if (data['assigneeId'] == 'rahim')
          'assignee': {'id': 'rahim', 'name': 'Rahim'},
      };
      return _json(task);
    }
    if (options.path == '/users') {
      return _json({
        'data': [
          {
            'id': 'rahim',
            'name': 'Rahim',
            'email': 'rahim@fieldops.test',
            'role': 'EMPLOYEE',
            'isActive': true,
          },
        ],
      });
    }
    if (options.path.endsWith('/activity')) return _json(<Object>[]);
    return _json({
      'data': [task],
      'meta': {'page': 1, 'limit': 20, 'total': 1, 'totalPages': 1},
    });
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

  Future<void> openTask(WidgetTester tester, Role role) async {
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
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix pump'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailsScreen), findsOneWidget);
  }

  Future<void> openForm(WidgetTester tester) async {
    await openTask(tester, Role.manager);
    await tester.tap(find.byTooltip('Edit task'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskAddScreen), findsOneWidget);
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
  }

  testWidgets('a manager edits a task and sees the new version', (
    tester,
  ) async {
    await openForm(tester);
    // The form starts with the task's values.
    expect(find.text('Old text'), findsOneWidget);
    expect(find.text('Station 3'), findsOneWidget);
    expect(find.text('Karim'), findsOneWidget);
    expect(find.textContaining('Jan 1 · '), findsOneWidget);

    await tester.enterText(field('Title'), ' Replace pump ');
    await tester.enterText(field('Description (optional)'), '');
    await tester.tap(find.text('Urgent'));
    await tapSave(tester);

    // The untouched deadline and assignee are not sent.
    expect(api.patch!.path, '/tasks/t1');
    expect(api.patch!.data, {
      'title': 'Replace pump',
      'description': null,
      'priority': 'URGENT',
      'locationName': 'Station 3',
    });
    expect(find.byType(TaskAddScreen), findsNothing);
    expect(find.byType(TaskDetailsScreen), findsOneWidget);
    expect(find.text('Replace pump'), findsOneWidget);
    expect(find.text('Task updated'), findsOneWidget);

    // The list behind it was refreshed too.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Replace pump'), findsOneWidget);
    expect(find.text('Fix pump'), findsNothing);
  });

  testWidgets('a new deadline and assignee are sent', (tester) async {
    await openForm(tester);
    await tester.ensureVisible(field('Deadline'));
    await tester.pumpAndSettle();
    await tester.tap(field('Deadline'));
    await tester.pumpAndSettle();
    // Overdue, so the calendar opens on today. The next month is safely later.
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final picker = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(picker);
    await tester.pumpAndSettle();
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahim').last);
    await tester.pumpAndSettle();
    await tapSave(tester);

    final data = api.patch!.data as Map<String, dynamic>;
    expect(data['assigneeId'], 'rahim');
    expect(
      DateTime.parse(data['dueAt'] as String).isAfter(DateTime.now()),
      isTrue,
    );
    expect(find.text('Rahim'), findsOneWidget);
  });

  testWidgets('a failed save keeps the form and shows the error', (
    tester,
  ) async {
    api.failPatch = true;
    await openForm(tester);
    await tapSave(tester);

    expect(find.byType(TaskAddScreen), findsOneWidget);
    expect(find.text('Bad task'), findsOneWidget);
  });

  testWidgets('employees have no edit button', (tester) async {
    await openTask(tester, Role.employee);

    expect(find.byTooltip('Edit task'), findsNothing);
  });
}

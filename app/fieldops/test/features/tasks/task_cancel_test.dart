import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/task_details_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_dashboards.dart';

/// Answers like the API, without a network. Holds one task, which DELETE
/// marks as cancelled.
class _FakeApi implements HttpClientAdapter {
  final deletedPaths = <String>[];
  bool failDelete = false;
  int listRequests = 0;
  String status = 'PENDING';

  Map<String, dynamic> get _task => {
    'id': 't1',
    'title': 'Fix pump',
    'status': status,
    'priority': 'HIGH',
    'dueAt': '2100-01-01T09:00:00.000Z',
    'assigneeId': 'rahim',
    'assignee': {'id': 'rahim', 'name': 'Rahim'},
    'createdById': 'm1',
    'createdAt': '2026-01-01T00:00:00.000Z',
    'updatedAt': '2026-01-01T00:00:00.000Z',
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'DELETE') {
      deletedPaths.add(options.path);
      if (failDelete) {
        return _json({'statusCode': 404, 'message': 'Task not found'}, 404);
      }
      status = 'CANCELLED';
      return _json(_task);
    }
    if (options.path.endsWith('/activity')) return _json(<Object>[]);
    listRequests++;
    return _json({
      'data': [_task],
      'meta': {'page': 1, 'limit': 20, 'total': 1, 'totalPages': 1},
    });
  }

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
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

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
    await tapText(tester, 'Tasks');
    await tapText(tester, 'Fix pump');
    expect(find.byType(TaskDetailsScreen), findsOneWidget);
  }

  TaskStatus shownStatus(WidgetTester tester) =>
      tester.widget<StatusBadge>(find.byType(StatusBadge)).status;

  bool canCancel(WidgetTester tester) => tester
      .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Cancel task'))
      .enabled;

  testWidgets('a manager confirms and the task is cancelled', (tester) async {
    await openTask(tester, Role.manager);
    expect(find.text('Update status'), findsNothing);

    await tapText(tester, 'Cancel task');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(api.deletedPaths, isEmpty); // Nothing happens before confirming.

    final listRequestsBefore = api.listRequests;
    await tapText(tester, 'Yes, cancel it');

    expect(api.deletedPaths, ['/tasks/t1']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(shownStatus(tester), TaskStatus.cancelled);
    expect(find.text('Task cancelled'), findsOneWidget);
    expect(canCancel(tester), isFalse);

    // The list behind it was refreshed too.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(api.listRequests, greaterThan(listRequestsBefore));
  });

  testWidgets('"Keep task" changes nothing', (tester) async {
    await openTask(tester, Role.manager);
    await tapText(tester, 'Cancel task');
    await tapText(tester, 'Keep task');

    expect(find.byType(AlertDialog), findsNothing);
    expect(api.deletedPaths, isEmpty);
    expect(shownStatus(tester), TaskStatus.pending);
  });

  testWidgets('a failed cancel keeps the dialog open with the error', (
    tester,
  ) async {
    api.failDelete = true;
    await openTask(tester, Role.manager);
    await tapText(tester, 'Cancel task');
    await tapText(tester, 'Yes, cancel it');

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Task not found'), findsOneWidget);
    expect(shownStatus(tester), TaskStatus.pending);
  });

  testWidgets('a completed task cannot be cancelled', (tester) async {
    api.status = 'COMPLETED';
    await openTask(tester, Role.manager);

    expect(canCancel(tester), isFalse);
  });

  testWidgets('employees update the status instead', (tester) async {
    await openTask(tester, Role.employee);

    expect(find.text('Cancel task'), findsNothing);
    expect(find.text('Update status'), findsOneWidget);
  });
}

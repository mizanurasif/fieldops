import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/paginated.dart';
import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/attachments/presentation/attachment_providers.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_activity.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/task_details_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Task _task(TaskStatus status) => Task(
  id: 'task-1',
  title: 'Fix water pump',
  description: null,
  status: status,
  priority: Priority.high,
  dueAt: DateTime(2100),
  locationName: null,
  lat: null,
  lng: null,
  assigneeId: 'user-1',
  assigneeName: 'Test User',
  createdById: 'manager-1',
  completedAt: null,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _FakeTasksRepository implements TasksRepository {
  AppException? error;
  TaskStatus? savedStatus;
  String? savedNote;
  int activityCalls = 0;
  List<TaskActivity> activity = [];

  @override
  Future<Paginated<Task>> getTasks({
    required int page,
    TaskStatus? status,
    String search = '',
  }) async => Paginated(
    data: const [],
    page: page,
    limit: 20,
    total: 0,
    totalPages: 0,
  );

  @override
  Future<Task> createTask({
    required String title,
    required String description,
    required Priority priority,
    required String locationName,
    required DateTime dueAt,
    required String assigneeId,
    double? lat,
    double? lng,
  }) async => _task(TaskStatus.pending);

  @override
  Future<Task> updateTask(
    String taskId, {
    required String title,
    required String description,
    required Priority priority,
    required String locationName,
    DateTime? dueAt,
    String? assigneeId,
  }) async => _task(TaskStatus.pending);

  @override
  Future<Task> cancelTask(String taskId) async => _task(TaskStatus.cancelled);

  @override
  Future<List<Task>> getOpenTasks() async => [];

  @override
  Future<List<TaskActivity>> getActivity(String taskId) async {
    activityCalls++;
    return activity;
  }

  @override
  Future<Task> updateStatus(
    String taskId, {
    required TaskStatus status,
    String note = '',
  }) async {
    if (error != null) throw error!;
    savedStatus = status;
    savedNote = note;
    return _task(status);
  }
}

void main() {
  late _FakeTasksRepository repository;
  setUp(() => repository = _FakeTasksRepository());

  Future<void> pumpDetails(WidgetTester tester, TaskStatus status) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tasksRepositoryProvider.overrideWithValue(repository),
          taskPhotosProvider.overrideWith((ref, taskId) => const []),
        ],
        child: MaterialApp(
          home: TaskDetailsScreen(taskId: 'task-1', task: _task(status)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder button(String text) => find.widgetWithText(FilledButton, text);

  testWidgets('saving sends the change and refreshes the page', (tester) async {
    await pumpDetails(tester, TaskStatus.pending);
    await tester.tap(button('Update status'));
    await tester.pumpAndSettle();

    // Nothing changed yet, so there is nothing to save.
    expect(tester.widget<FilledButton>(button('Save')).enabled, isFalse);

    await tester.tap(find.text('In progress'));
    await tester.enterText(find.byType(TextField), ' On site ');
    await tester.pump();
    await tester.tap(button('Save'));
    await tester.pumpAndSettle();

    expect(repository.savedStatus, TaskStatus.inProgress);
    expect(repository.savedNote, 'On site');
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<StatusBadge>(find.byType(StatusBadge)).status,
      TaskStatus.inProgress,
    );
    expect(repository.activityCalls, 2);
  });

  testWidgets('a note can be added without changing the status', (
    tester,
  ) async {
    await pumpDetails(tester, TaskStatus.pending);
    await tester.tap(button('Update status'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Waiting for parts');
    await tester.pump();
    await tester.tap(button('Save'));
    await tester.pumpAndSettle();

    expect(repository.savedStatus, TaskStatus.pending);
    expect(repository.savedNote, 'Waiting for parts');
  });

  testWidgets('the timeline shows status, then note, then date', (
    tester,
  ) async {
    repository.activity = [
      TaskActivity(
        id: 'activity-1',
        taskId: 'task-1',
        taskTitle: 'Fix water pump',
        userId: 'user-1',
        userName: 'Rahim',
        fromStatus: TaskStatus.pending,
        toStatus: TaskStatus.pending,
        note: 'Waiting for parts',
        lat: null,
        lng: null,
        createdAt: DateTime(2026, 12, 23, 9),
      ),
    ];
    await pumpDetails(tester, TaskStatus.inProgress);

    // The badge says "In progress", so "Pending" is only in the timeline.
    final status = tester.getTopLeft(find.text('Pending')).dy;
    final note = tester.getTopLeft(find.text('Waiting for parts')).dy;
    final date = tester.getTopLeft(find.textContaining('Rahim · ')).dy;
    expect(status, lessThan(note));
    expect(note, lessThan(date));
  });

  testWidgets('a failed save keeps the dialog open with the error', (
    tester,
  ) async {
    repository.error = const AppException('No connection');
    await pumpDetails(tester, TaskStatus.inProgress);
    await tester.tap(button('Update status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed'));
    await tester.pump();
    await tester.tap(button('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('No connection'), findsOneWidget);
  });

  testWidgets('a completed task cannot be updated', (tester) async {
    await pumpDetails(tester, TaskStatus.completed);

    expect(
      tester.widget<FilledButton>(button('Update status')).enabled,
      isFalse,
    );
  });
}

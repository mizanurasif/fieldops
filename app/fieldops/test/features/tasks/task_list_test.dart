import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/task_filter_status.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:fieldops/features/tasks/task_list_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';

/// Pages through [titles] like the API does.
class _FakeApi implements HttpClientAdapter {
  List<String> titles = [for (var i = 1; i <= 45; i++) 'Task $i'];

  /// The page numbers asked for, in order.
  final pages = <int>[];
  int? failPage;

  /// When set, requests without a search wait for it.
  Completer<void>? gate;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final page = options.queryParameters['page'] as int;
    final limit = options.queryParameters['limit'] as int;
    final search = options.queryParameters['search'] as String?;
    pages.add(page);
    if (search == null) await gate?.future;
    if (page == failPage) {
      return _json({'statusCode': 500, 'message': 'Server is down'}, 500);
    }

    final found = titles.where((t) => search == null || t == search).toList();
    final start = min((page - 1) * limit, found.length);
    final end = min(start + limit, found.length);
    return _json({
      'data': [for (final title in found.sublist(start, end)) _task(title)],
      'meta': {
        'page': page,
        'limit': limit,
        'total': found.length,
        'totalPages': (found.length / limit).ceil(),
      },
    });
  }

  Map<String, dynamic> _task(String title) => {
    'id': title,
    'title': title,
    'status': 'PENDING',
    'priority': 'HIGH',
    'dueAt': '2100-01-01T09:00:00.000Z',
    'assigneeId': 'rahim',
    'assignee': {'id': 'rahim', 'name': 'Rahim'},
    'createdById': 'm1',
    'createdAt': '2026-01-01T00:00:00.000Z',
    'updatedAt': '2026-01-01T00:00:00.000Z',
  };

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
  late ProviderContainer container;
  setUp(() => api = _FakeApi());

  Future<void> pumpList(WidgetTester tester, {bool settle = true}) async {
    container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(
          () => FakeAuthController(startUser: testUser(Role.manager)),
        ),
        dioProvider.overrideWithValue(Dio()..httpClientAdapter = api),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TaskListScreen()),
      ),
    );
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  Future<void> scrollTo(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      400,
      maxScrolls: 100,
      // The search box has a Scrollable too, so ask for the list's own.
      scrollable: find.descendant(
        of: find.byType(PagedListView<int, Task>),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> loadedTitles() => [
    for (final task in container.read(tasksProvider).items) task.title,
  ];

  testWidgets('scrolling loads every page once, then stops', (tester) async {
    await pumpList(tester);
    expect(api.pages, [1]); // Page 2 waits until the user scrolls.

    await scrollTo(tester, 'No more tasks');

    expect(api.pages, [1, 2, 3]);
    expect(loadedTitles(), api.titles);
  });

  testWidgets('a failed page keeps the loaded tasks and can be retried', (
    tester,
  ) async {
    api.failPage = 2;
    await pumpList(tester);
    await scrollTo(tester, 'Server is down');
    expect(loadedTitles(), hasLength(20));

    api.failPage = null;
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Server is down'), findsNothing);
    expect(loadedTitles().length, greaterThan(20));
  });

  testWidgets('a failed first page can be retried', (tester) async {
    api.failPage = 1;
    await pumpList(tester);
    expect(find.text('Server is down'), findsOneWidget);

    api.failPage = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Task 1'), findsOneWidget);
  });

  testWidgets('a task created while scrolling is not shown twice', (
    tester,
  ) async {
    await pumpList(tester);
    // Moves Task 20 from the end of page 1 to the start of page 2.
    api.titles = ['New task', ...api.titles];
    await scrollTo(tester, 'No more tasks');

    final titles = loadedTitles();
    expect(titles.toSet(), hasLength(titles.length));
    expect(titles, contains('Task 45'));
  });

  testWidgets('an answer for an old search is ignored', (tester) async {
    api.gate = Completer<void>();
    await pumpList(tester, settle: false); // Page 1 is still on its way.
    // Dio sends a request after a short timer, so let some time pass. Not
    // pumpAndSettle: the spinner never settles while the answer is held back.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(api.pages, [1]);

    container.read(taskFilterProvider.notifier).setSearch('Task 7');
    await tester.pumpAndSettle();
    expect(loadedTitles(), ['Task 7']);

    api.gate!.complete(); // The old answer arrives late.
    await tester.pumpAndSettle();
    expect(loadedTitles(), ['Task 7']);
  });

  testWidgets('pulling down starts again at page 1', (tester) async {
    await pumpList(tester);
    api.titles = ['New task', ...api.titles];
    await tester.fling(find.text('Task 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(api.pages, [1, 1]);
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets('an empty list says so', (tester) async {
    api.titles = [];
    await pumpList(tester);

    expect(find.text('No tasks found'), findsOneWidget);
    expect(api.pages, [1]);
  });

  testWidgets("a new login doesn't see the last user's tasks", (tester) async {
    await pumpList(tester);
    api.titles = ['Only mine'];
    await container.read(authControllerProvider.notifier).logout();
    await tester.pumpAndSettle();

    expect(loadedTitles(), ['Only mine']);
  });
}

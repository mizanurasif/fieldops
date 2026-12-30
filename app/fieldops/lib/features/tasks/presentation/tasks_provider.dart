import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/task_filter_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

/// The task list, loaded page by page. Its state is the package's
/// [PagingState]: the pages so far, whether one is loading, and the error if
/// the last one failed. The `int` is the page number.
class TasksNotifier extends Notifier<PagingState<int, Task>> {
  /// Starts with no pages. The PagedListView sees that and asks for page 1.
  ///
  /// Runs again when the filter or search changes, when a different user logs
  /// in, and when another controller invalidates tasksProvider.
  @override
  PagingState<int, Task> build() {
    ref
      ..watch(taskFilterProvider)
      ..watch(authControllerProvider.select((auth) => auth.value?.id));
    return PagingState();
  }

  /// Loads the next page and adds it to the list. PagedListView calls this
  /// while the user scrolls.
  Future<void> fetchNextPage() async {
    if (state.isLoading || !state.hasNextPage) return;

    final filter = ref.read(taskFilterProvider);
    final loading = state.copyWith(isLoading: true, error: null);
    state = loading;

    // If build() ran while we waited (e.g. the filter changed), the list
    // started over and this answer belongs to the old one.
    bool isOutdated() => !ref.mounted || !identical(state, loading);

    try {
      final pageKey = loading.nextIntPageKey; // The last page number + 1.
      final page = await ref
          .read(tasksRepositoryProvider)
          .getTasks(page: pageKey, status: filter.status, search: filter.search);
      if (isOutdated()) return;

      // A task created in the meantime moves the others down one place, so
      // this page can repeat a task we already have.
      final knownIds = {for (final task in loading.items) task.id};
      state = loading.copyWith(
        pages: [
          ...loading.pages,
          page.data.where((task) => !knownIds.contains(task.id)).toList(),
        ],
        keys: [...loading.keys, pageKey],
        hasNextPage: page.hasNextPage,
        isLoading: false,
      );
    } catch (e) {
      if (isOutdated()) return;
      // Keeps the pages that did load.
      state = loading.copyWith(error: e, isLoading: false);
    }
  }
}

final tasksProvider = NotifierProvider<TasksNotifier, PagingState<int, Task>>(
  TasksNotifier.new,
);

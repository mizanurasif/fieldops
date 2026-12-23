import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_activity.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TasksRepository {
  TasksRepository(this._dio);
  final Dio _dio;

  Future<List<Task>> getTasks({TaskStatus? status, String search = ''}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/tasks',
        queryParameters: {
          if (status != null) 'status': status.json,
          if (search.isNotEmpty) 'search': search,
        },
      );
      List<Task> tasks = (response.data!['data'] as List)
          .map((i) => Task.fromJson(i as Map<String, dynamic>))
          .toList();
      return tasks;
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// Pending and in-progress tasks, soonest deadline first. The API sends
  /// employees only their own.
  Future<List<Task>> getOpenTasks() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/tasks',
        queryParameters: {
          'status': '${TaskStatus.pending.json},${TaskStatus.inProgress.json}',
          'limit': 50, // The API's maximum.
        },
      );
      return (response.data!['data'] as List)
          .map((i) => Task.fromJson(i as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// The task's status history, newest first.
  Future<List<TaskActivity>> getActivity(String taskId) async {
    try {
      // This endpoint sends a plain list, not { data, meta }.
      final response = await _dio.get<List<dynamic>>('/tasks/$taskId/activity');
      return response.data!
          .map((i) => TaskActivity.fromJson(i as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// Adds one entry to the task's history: a new status, or another [note] on
  /// the current one. Only the assignee may do this. Returns the updated task.
  Future<Task> updateStatus(
    String taskId, {
    required TaskStatus status,
    String note = '',
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/tasks/$taskId/status',
        data: {'status': status.json, if (note.isNotEmpty) 'note': note},
      );
      return Task.fromJson(response.data!);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(ref.watch(dioProvider)),
);

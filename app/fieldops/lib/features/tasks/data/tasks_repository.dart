import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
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
}

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(ref.watch(dioProvider)),
);

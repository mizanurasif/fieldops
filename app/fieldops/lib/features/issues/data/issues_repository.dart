import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/domain/issue_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IssuesRepository {
  IssuesRepository(this._dio);
  final Dio _dio;

  /// Newest first. Without filters, the API sends managers every issue, and
  /// employees those they reported or are assigned to. Pass a user id to
  /// [reportedById] or [assigneeId] to narrow that down.
  Future<List<Issue>> getIssues({
    String? reportedById,
    String? assigneeId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/issues',
        queryParameters: {
          'limit': 50, // The API's maximum.
          'reportedById': ?reportedById, // Left out when null.
          'assigneeId': ?assigneeId,
        },
      );
      return (response.data!['data'] as List)
          .map((i) => Issue.fromJson(i as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// GET /issues/:id.
  Future<Issue> getIssue(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/issues/$id');
      return Issue.fromJson(response.data!);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// PATCH /issues/:id. Only what you pass changes. Managers may change
  /// everything, the reporter everything except [status] and [assigneeId],
  /// and the assignee may only set the status to resolved.
  Future<Issue> updateIssue(
    String id, {
    String? title,
    String? description,
    IssueCategory? category,
    IssueSeverity? severity,
    IssueStatus? status,
    String? assigneeId,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/issues/$id',
        data: {
          'title': ?title, // Each one is left out when null.
          'description': ?description,
          'category': ?category?.json,
          'severity': ?severity?.json,
          'status': ?status?.json,
          'assigneeId': ?assigneeId,
        },
      );
      return Issue.fromJson(response.data!);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// POST /issues. The server sets the status (Open) and the reporter (the
  /// logged-in user) itself, and rejects them if they are sent.
  Future<Issue> createIssue({
    required String title,
    required String description,
    required IssueCategory category,
    required IssueSeverity severity,
    String? taskId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/issues',
        data: {
          'title': title,
          'description': description,
          'category': category.json,
          'severity': severity.json,
          'taskId': ?taskId, // Left out when null.
        },
      );
      return Issue.fromJson(response.data!);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

final issuesRepositoryProvider = Provider<IssuesRepository>(
  (ref) => IssuesRepository(ref.watch(dioProvider)),
);

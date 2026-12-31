import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/attachments/domain/attachment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AttachmentsRepository {
  AttachmentsRepository(this._dio);
  final Dio _dio;

  /// Adds photos to an issue. Returns how many failed to upload.
  Future<int> uploadIssuePhotos(String issueId, List<Uint8List> photos) =>
      _upload({'issueId': issueId}, photos);

  /// Adds photos to a task. Returns how many failed to upload.
  Future<int> uploadTaskPhotos(String taskId, List<Uint8List> photos) =>
      _upload({'taskId': taskId}, photos);

  Future<List<Attachment>> getIssuePhotos(String issueId) =>
      _getList({'issueId': issueId});

  Future<List<Attachment>> getTaskPhotos(String taskId) =>
      _getList({'taskId': taskId});

  /// POST /uploads, once per photo. A failed photo is counted, not thrown: the
  /// issue or task is already saved, and sending its form again would save it
  /// twice.
  Future<int> _upload(
    Map<String, String> target,
    List<Uint8List> photos,
  ) async {
    var failed = 0;
    for (final photo in photos) {
      try {
        await _dio.post<void>(
          '/uploads',
          // FormData makes Dio send a multipart form instead of JSON.
          data: FormData.fromMap({
            ...target,
            // The API needs a file name to see this as a file, but ignores it.
            'file': MultipartFile.fromBytes(photo, filename: 'photo.jpg'),
          }),
        );
      } on DioException {
        failed++;
      }
    }
    return failed;
  }

  /// GET /uploads?issueId=… or ?taskId=… The list, without the photos
  /// themselves.
  Future<List<Attachment>> _getList(Map<String, String> target) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/uploads',
        queryParameters: target,
      );
      return response.data!
          .map((a) => Attachment.fromJson(a as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// GET /uploads/:id. The photo itself.
  Future<Uint8List> getPhoto(String id) async {
    try {
      final response = await _dio.get<Uint8List>(
        '/uploads/$id',
        options: Options(responseType: ResponseType.bytes), // Not JSON.
      );
      return response.data!;
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

final attachmentsRepositoryProvider = Provider<AttachmentsRepository>(
  (ref) => AttachmentsRepository(ref.watch(dioProvider)),
);
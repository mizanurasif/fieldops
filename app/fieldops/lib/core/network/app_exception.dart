import 'package:dio/dio.dart';

/// The only error type the UI sees. Repositories catch Dio's errors and turn
/// them into this, so screens can show [message] without knowing about HTTP.
class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  /// Turns a Dio failure into a short message for the user.
  factory AppException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return const AppException(
          "Can't reach the server. Check your connection and try again.",
        );
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        return AppException(
          _serverMessage(e.response?.data) ?? _messageForStatus(status),
          statusCode: status,
        );
      case DioExceptionType.cancel:
        return const AppException('The request was cancelled.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const AppException('Something went wrong. Please try again.');
    }
  }

  final String message;

  /// The HTTP status code, if the server answered (e.g. 403, 404).
  final int? statusCode;

  /// NestJS error bodies look like `{"statusCode": 400, "message": "..."}`;
  /// validation errors send `message` as a list of strings.
  static String? _serverMessage(Object? data) {
    if (data is! Map) return null;
    final message = data['message'];
    if (message is String) return message;
    if (message is List && message.isNotEmpty) return message.join('\n');
    return null;
  }

  static String _messageForStatus(int? status) => switch (status) {
    400 => 'Some of the information is not valid.',
    401 => 'Your session has expired. Please log in again.',
    403 => "You don't have permission to do that.",
    404 => 'Not found. It may have been deleted.',
    final s? when s >= 500 => 'The server had a problem. Please try again.',
    _ => 'Something went wrong. Please try again.',
  };

  @override
  String toString() => 'AppException($statusCode): $message';
}

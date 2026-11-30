import 'dart:convert';

import 'package:dio/dio.dart';

/// Our own error type.
/// The UI never deals with DioException directly — it only gets a clear message.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  /// Converts any DioException into a user-friendly ApiException.
  factory ApiException.fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return const ApiException('Connection timed out. Please try again.');
      case DioExceptionType.sendTimeout:
        return const ApiException('Sending the request took too long.');
      case DioExceptionType.receiveTimeout:
        return const ApiException('The server took too long to respond.');
      case DioExceptionType.transformTimeout:
        return const ApiException('Processing the response took too long.');
      case DioExceptionType.connectionError:
        return const ApiException(
          'No internet connection. Check your network and try again.',
        );
      case DioExceptionType.cancel:
        return const ApiException('Request was cancelled.');
      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed (bad certificate).');
      case DioExceptionType.badResponse:
        return ApiException._fromResponse(e.response);
      case DioExceptionType.unknown:
        // Dio 5 maps SocketException to connectionError, but be safe.
        if (e.error.toString().contains('SocketException')) {
          return const ApiException(
            'No internet connection. Check your network and try again.',
          );
        }
        return const ApiException('Something went wrong. Please try again.');
    }
  }

  /// The server answered, but with an error status code.
  /// If the body has a JSON:API "errors" array, its first detail is the
  /// best message we can show: the server tells us exactly what was wrong.
  factory ApiException._fromResponse(Response<dynamic>? response) {
    final code = response?.statusCode;
    final detail = _firstErrorDetail(response?.data);
    if (detail != null) return ApiException(detail, statusCode: code);

    switch (code) {
      case 400:
        return ApiException(
          'Bad request: the app sent a request the server does not accept.',
          statusCode: code,
        );
      case 401:
        return ApiException('Unauthorized. Please log in again.', statusCode: code);
      case 403:
        return ApiException("You don't have permission to do this.", statusCode: code);
      case 404:
        return ApiException('Requested data was not found.', statusCode: code);
      case 406:
        return ApiException(
          'Not acceptable: the server cannot send data in the format the app asked for.',
          statusCode: code,
        );
      case 429:
        return ApiException('Too many requests. Slow down a little.', statusCode: code);
      case 500:
      case 502:
      case 503:
        return ApiException('Server error. Please try again later.', statusCode: code);
      default:
        return ApiException('Unexpected error ($code).', statusCode: code);
    }
  }

  /// Reads errors[0].detail from a JSON:API error body, safely.
  static String? _firstErrorDetail(dynamic data) {
    var body = data;
    if (body is String) {
      try {
        body = jsonDecode(body);
      } catch (_) {
        return null;
      }
    }
    if (body is! Map) return null;
    final errors = body['errors'];
    if (errors is! List || errors.isEmpty) return null;
    final first = errors.first;
    if (first is! Map) return null;
    final detail = first['detail'];
    if (detail is String && detail.trim().isNotEmpty) return detail;
    final title = first['title'];
    if (title is String && title.trim().isNotEmpty) return title;
    return null;
  }

  @override
  String toString() => message;
}

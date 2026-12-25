import 'dart:convert';

import 'package:al_furqan/enums/error_type.dart';
import 'package:dio/dio.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'error_response.freezed.dart';

@freezed
abstract class ErrorResponse with _$ErrorResponse {
  const ErrorResponse._();

  const factory ErrorResponse({
    required int? statusCode,
    required String? message,
    ErrorType? errorType,
  }) = _ErrorResponse;

  factory ErrorResponse.fromResponse({
    required Response response,
    bool isByteData = false,
  }) {
    Object? body = response.data;
    if (isByteData && body is List<int>) {
      try {
        body = jsonDecode(utf8.decode(body));
      } on FormatException {
        body = null;
      }
    }
    final data = body is Map ? body : const {};
    final code = data['errorCode'];
    final type = code is int
        ? ErrorType.values.firstWhere(
            (e) => e.code == code,
            orElse: () => ErrorType.UNKNOWN,
          )
        : null;
    final messages = data['messages'];
    final serverMessage =
        data['message'] ??
        (messages is List ? messages.firstOrNull : messages) ??
        data['errors'];
    final message = type != null && !type.allowErrorMessageFromServer
        ? type.errorMessage
        : serverMessage?.toString() ??
              type?.errorMessage ??
              response.statusMessage;
    return ErrorResponse(
      statusCode: response.statusCode,
      message: message == null || message.trim().isEmpty ? null : message,
      errorType: type,
    );
  }
}

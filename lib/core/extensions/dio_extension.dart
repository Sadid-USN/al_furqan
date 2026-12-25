import 'dart:io';

import 'package:al_furqan/constants/http_constants.dart';
import 'package:al_furqan/network/error_response.dart';
import 'package:al_furqan/network/remote_response.dart';
import 'package:al_furqan/network/response_data.dart';
import 'package:al_furqan/validators/alias.dart';
import 'package:dio/dio.dart';

extension DioErrorX on DioException {
  bool get isNoConnectionException =>
      type == DioExceptionType.connectionError || error is SocketException;

  bool get isConnectionTimeoutException =>
      type == DioExceptionType.connectionTimeout ||
      type == DioExceptionType.receiveTimeout ||
      type == DioExceptionType.sendTimeout;
}

extension ResponseX on Response {
  /// is response successful
  bool get isSuccess => statusCode != null ? statusCode! ~/ 100 == 2 : false;
}

extension DioX on Dio {
  Duration get fileUploadTimeout => const Duration(seconds: 60);

  static Dio setupDio({
    required String serverUrl,
    required List<Interceptor> interceptors,
  }) {
    return Dio()
      ..options = BaseOptions(
        baseUrl: serverUrl,
        contentType: HttpConstants.jsonContentType,
        validateStatus: (status) => status != null,
        connectTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
      )
      ..interceptors.addAll(interceptors);
  }

  static Future<FormData> buildMultiPartWithMultipleFile({
    required List<String> filePaths,
    required String fileFieldKey,
    Json? json,
  }) async {
    final formData = FormData.fromMap(json ?? {});
    for (final path in filePaths) {
      formData.files.add(
        MapEntry(fileFieldKey, await MultipartFile.fromFile(path)),
      );
    }
    return formData;
  }

  static Future<FormData> buildMultiPart({
    required String? filePath,
    required String fileFieldKey,
    Json? json,
  }) => buildMultiPartWithMultipleFile(
    filePaths: [?filePath],
    fileFieldKey: fileFieldKey,
    json: json,
  );

  Future<RemoteResponse<T>> makeRequest<T>({
    required Future<Response> Function() request,
    required T Function(dynamic json) parse,
    bool isByteData = false,
  }) async {
    try {
      final response = await request();

      if (response.isSuccess && response.statusCode == HttpStatus.ok) {
        try {
          final data = parse(response.data);

          return RemoteResponse.dataWithHeaders(
            ResponseData(data: data, headers: response.headers),
          );
        } catch (_) {
          return const RemoteResponse.parsingError();
        }
      }

      /// Handling responses without text
      if (response.statusCode == HttpStatus.created) {
        return const RemoteResponse.created();
      } else if (response.statusCode == HttpStatus.notModified) {
        return const RemoteResponse.notModified();
      } else if (response.statusCode == HttpStatus.unauthorized) {
        return const RemoteResponse.unAuthorized();
      } else {
        final errorResponse = ErrorResponse.fromResponse(
          response: response,
          isByteData: isByteData,
        );

        switch (response.statusCode) {
          case HttpStatus.badRequest:
            return RemoteResponse.badRequest(errorResponse);
          case HttpStatus.forbidden:
            return RemoteResponse.forbidden(errorResponse);
          case HttpStatus.notFound:
            return RemoteResponse.notFound(errorResponse);
          case HttpStatus.methodNotAllowed:
            return RemoteResponse.methodNotAllowed(errorResponse);
          case HttpStatus.requestEntityTooLarge:
            return RemoteResponse.contentTooLarge(errorResponse);
          case HttpStatus.tooManyRequests:
            return RemoteResponse.tooManyRequest(errorResponse);
          case HttpStatus.conflict:
            return RemoteResponse.conflict(errorResponse);
          case HttpStatus.locked:
            return RemoteResponse.locked(errorResponse);
          case HttpStatus.upgradeRequired:
            return RemoteResponse.upgradeRequired(errorResponse);
          case HttpStatus.internalServerError:
            return const RemoteResponse.internalServerError();
          case HttpStatus.notImplemented:
            return const RemoteResponse.internalServerError();
          case HttpStatus.badGateway:
            return const RemoteResponse.internalServerError();
          case HttpStatus.serviceUnavailable:
            return const RemoteResponse.serviceUnavailable();
        }

        return RemoteResponse.statusNotHandled(errorResponse);
      }
    } on DioException catch (e) {
      if (e.isNoConnectionException) {
        return const RemoteResponse.noConnection();
      } else if (e.isConnectionTimeoutException) {
        return const RemoteResponse.connectionTimeout();
      } else {
        return const RemoteResponse.unknownError();
      }
    } catch (_) {
      return const RemoteResponse.unknownError();
    }
  }
}

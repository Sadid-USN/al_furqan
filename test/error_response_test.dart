import 'dart:convert';

import 'package:al_furqan/network/error_response.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('error messages are read from byte responses', () {
    final response = Response(
      requestOptions: RequestOptions(),
      statusCode: 400,
      data: utf8.encode('{"messages":["Ошибка"]}'),
    );
    expect(
      ErrorResponse.fromResponse(response: response, isByteData: true).message,
      'Ошибка',
    );
  });

  test('invalid bytes preserve the HTTP status message', () {
    final response = Response(
      requestOptions: RequestOptions(),
      statusCode: 503,
      statusMessage: 'Unavailable',
      data: [255],
    );
    expect(
      ErrorResponse.fromResponse(response: response, isByteData: true).message,
      'Unavailable',
    );
  });
}

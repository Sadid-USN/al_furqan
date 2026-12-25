import 'synthetic.dart';

import 'dart:convert';

import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/foundation_repository.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class Store implements ReaderStore {
  final values = <String, String>{};
  bool writable = true;
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    if (!writable) throw Failure.storage;
    values[key] = value;
  }

  @override
  Future<void> close() async {}
}

void main() {
  for (final (host, type, expected) in [
    ('127.0.0.1', DioExceptionType.connectionError, Failure.localUsb),
    ('10.0.0.139', DioExceptionType.connectionTimeout, Failure.localNetwork),
    ('example.test', DioExceptionType.badCertificate, Failure.secureConnection),
    ('example.test', DioExceptionType.connectionError, Failure.offline),
  ]) {
    test('reader connection failure for $host maps to $expected', () async {
      final client = Dio(
        BaseOptions(baseUrl: 'https://$host/reader/production/'),
      );
      final api = FoundationApi(client);
      addTearDown(api.close);
      var calls = 0;
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls++;
            handler.reject(DioException(requestOptions: options, type: type));
          },
        ),
      );
      await expectLater(api.get('chapters'), throwsA(expected));
      expect(calls, expected == Failure.secureConnection ? 1 : 3);
      expect(expected.isConnectionError, isTrue);
    });
  }
  test('a final heading belongs to the page but its ayahs do not', () {
    final page = envelope(fixture(3));
    final words = page['words'] as List;
    words.removeRange(words.length - 4, words.length);
    page['total_words'] = words.length;
    final title = {
      'line_number': 15,
      'line_type': 'surah_name',
      'surah_number': 3,
    };
    page['lines'] = [title];
    final leaf = decodePage(page, 3);
    expect(leaf.titles, {15: 3});
    expect(leaf.refs.last.surah, 2);
    title['surah_number'] = 4;
    expect(() => decodePage(page, 3), throwsA(Failure.invalid));
    title['surah_number'] = 3;
    words.last['char_type_name'] = 'word';
    expect(() => decodePage(page, 3), throwsA(Failure.invalid));
  });

  late Store store;
  late FoundationApi api;
  late FoundationRepository repo;
  late List<String> requests;
  late int status;
  late String body;
  setUp(() {
    store = Store();
    requests = [];
    status = 200;
    body = jsonEncode(fixture(1));
    final dio = Dio(
      BaseOptions(baseUrl: 'https://test.invalid/reader/prelive/'),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request.path);
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: status,
              data: body,
              headers: Headers.fromMap({
                'retry-after': [status == 429 ? '120' : '0'],
              }),
            ),
          );
        },
      ),
    );
    api = FoundationApi(dio);
    repo = FoundationRepository(api, store);
    addTearDown(repo.close);
  });
  test(
    'cold start uses valid local content and reports offline miss',
    () async {
      const pos = Position(page: 1, back: true, marks: {1, 604});
      await repo.save(pos);
      final data = await repo.page(1);
      status = 503;
      final cold = FoundationRepository(api, store);
      expect(await cold.restore(), pos);
      expect(await cold.page(1), data);
      expect(requests, ['pages/1']);
      await expectLater(cold.page(2), throwsA(Failure.server));
      expect(requests.length, 4);
      expect(await cold.page(1), data);
    },
  );
  test(
    'ignore incompatible legacy cache and repair invalid local data',
    () async {
      store.values['chached_surah'] = 'legacy';
      await repo.page(1);
      store.values[store.values.keys.last] = '{';
      expect((await repo.page(1)).refs.length, 7);
      expect(requests.length, 2);
      expect(store.values['chached_surah'], 'legacy');
    },
  );
  test('failed write cannot mark a page as available', () async {
    store.writable = false;
    await expectLater(repo.page(1), throwsA(Failure.storage));
    expect(store.values, isEmpty);
  });
  test('partial and malformed JSON never become offline pages', () async {
    for (final bad in [
      '{',
      jsonEncode({
        'success': true,
        'data': {'page': 1},
      }),
    ]) {
      body = bad;
      await expectLater(repo.page(1), throwsA(Failure.invalid));
    }
    expect(store.values, isEmpty);
  });
  test('deduplicate and respect Retry-After without retry storm', () async {
    status = 429;
    final a = api.get('pages/1');
    final b = api.get('pages/1');
    expect(identical(a, b), isTrue);
    await expectLater(a, throwsA(Failure.busy));
    expect(requests.length, 1);
  });
  test('400 and 404 do not retry', () async {
    status = 400;
    await expectLater(repo.page(1), throwsA(Failure.invalid));
    status = 404;
    await expectLater(repo.page(1), throwsA(Failure.unavailable));
    expect(requests.length, 2);
  });
  test('continued verse is marked on both halves, without slicing text', () {
    final data = envelope(jsonDecode(body));
    final words = data['words'] as List;
    Leaf part(List items) =>
        decodePage({...data, 'words': items, 'total_words': items.length}, 1);
    final first = part(words.take(2).toList());
    final last = part(words.skip(2).toList());
    expect(first.partial(first.refs.first), true);
    expect(last.partial(first.refs.first), true);
    expect(last.partial(last.refs.last), false);
  });
}

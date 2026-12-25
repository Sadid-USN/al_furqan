import 'dart:convert';

import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/sync.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late SqliteStore store;
  setUp(() => store = SqliteStore(path: inMemoryDatabasePath));
  tearDown(() => store.close());
  test(
    'division number comes from the matching interval and verse mapping',
    () {
      const row = {
        'id': 99,
        'hizb_number': 2,
        'first_verse_id': 5,
        'last_verse_id': 10,
        'verse_mapping': {'3': '1-6'},
      };
      expect(divisionNumbers('hizb', [row], {6: (surah: 3, ayah: 2)}), [2]);
      expect(
        () => divisionNumbers('hizb', [row], {6: (surah: 3, ayah: 7)}),
        throwsA(Failure.invalid),
      );
    },
  );
  test(
    'concurrent sync completes once and subsequent reads use SQLite',
    () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://demo.invalid/reader/prelive/'),
      );
      var calls = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            calls++;
            h.resolve(
              Response(
                requestOptions: r,
                statusCode: 200,
                data: jsonEncode({
                  'data': {
                    'group': 'translations',
                    'id': 8,
                    'checkpoint': 'ok',
                    'changes': [
                      {
                        'op': 'replace',
                        'rows': [
                          {'id': 1, 'verse_key': '1:1', 'text': 'Demo'},
                        ],
                      },
                    ],
                  },
                }),
              ),
            );
          },
        ),
      );
      final api = FoundationApi(dio);
      addTearDown(api.close);
      final sync = ContentSync(api, store);
      const r = (group: 'translations', id: 8);
      await Future.wait([sync.ensure(r), sync.ensure(r)])
          .timeout(const Duration(seconds: 5));
      await sync.ensure(r);
      expect(calls, 1);
      expect((await sync.rows(r, 'translation', 1)).single['text'], 'Demo');
    },
  );

  test(
    'v1 preferences keep bookmarks, side and progress but isolate provider IDs',
    () async {
      await store.write(
        'madinah:position',
        jsonEncode(
          const SavedReader(
            144,
            true,
            false,
            true,
            {5, 604},
            (id: '5', language: 'xx', name: 'sample', tafsir: false),
            (id: 5, name: 'Test'),
          ).toJson(),
        ),
      );
      expect(
        await store.restore(),
        const Position(
          page: 144,
          back: true,
          dark: false,
          informed: true,
          marks: {5, 604},
        ),
      );
    },
  );
  test(
    'expired online content is deleted without touching bookmarks',
    () async {
      await store.save(const Position(marks: {5}));
      await store.write('online:test', 'sample');
      await store.access((db) => db.update('online', {'expires': 0}));
      expect(await store.read('online:test'), isNull);
      expect((await store.restore()).marks, {5});
    },
  );
  test('sync replaces rows, rolls back bad snapshot, updates and removes atomically', () async {
    const r = (group: 'translations', id: 8);
    const row = {'id': 1, 'verse_key': '1:1', 'text': 'TEST'};
    final api = FoundationApi(
      Dio(BaseOptions(baseUrl: 'https://test.invalid/reader/prelive/')),
    );
    addTearDown(api.close);
    final sync = ContentSync(api, store);
    Future<void> apply(Json c, String token) async {
      final delta = parseDelta(
        jsonEncode({
          'data': {
            'group': r.group,
            'id': r.id,
            'changes': [c],
            'checkpoint': token,
          },
        }),
        r,
      );
      await store.access(
        (db) => db.transaction(
          (txn) => applyDelta(txn, sync.scope(r), r, delta, 1),
        ),
      );
    }

    await apply({
      'op': 'replace',
      'rows': [row],
    }, 'a');
    await expectLater(
      apply({
        'op': 'replace',
        'rows': [row, row],
      }, 'b'),
      throwsA(Failure.storage),
    );
    expect(
      (await store.access((db) => db.query('checkpoints'))).single['token'],
      'a',
    );
    expect(await sync.rows(r, 'translation', 1), [row]);
    await apply({
      'op': 'put',
      'kind': 'translation',
      'key': '1',
      'data': {...row, 'text': 'updated'},
    }, 'c');
    expect((await sync.rows(r, 'translation', 1)).single['text'], 'updated');
    await apply({'op': 'remove'}, 'd');
    expect(await sync.rows(r, 'translation', 1), isEmpty);
  });
  test('CDN allowlist and recitation identity are mandatory', () {
    const voice = (id: 5, name: 'demo');
    const ref = (surah: 1, ayah: 1);
    Recording track(String url) => decodeRecording(
      {'id': 1, 'verse_key': ref.key, 'recitation_id': 5, 'url': url},
      ref,
      voice,
    );
    expect(track('a.mp3').url.host, 'verses.quran.foundation');
    expect(track('//mirrors.quranicaudio.com/test').url.scheme, 'https');
    for (final url in [
      'http://verses.quran.foundation/a',
      'https://invalid.test',
      '//verses.quran.foundation@invalid.test/a',
    ]) {
      expect(() => track(url), throwsA(Failure.invalid));
    }
  });
  test(
    'ayah timing requires exact word coverage and verified playback duration',
    () {
      final track = decodeRecording(
        {
          'recitation_id': 5,
          'verse_key': '1:1',
          'id': 1,
          'url': 'test.mp3',
          'word_count': 2,
          'segments': [
            [0, 1, 10, 50],
            [1, 2, 60, 110],
          ],
        },
        (surah: 1, ayah: 1),
        (id: 5, name: 'test'),
      );
      const duration = Duration(milliseconds: 120);
      expect(highlighted(track, const Duration(milliseconds: 65), duration), 2);
      expect(highlighted(track, const Duration(milliseconds: 20), duration), 1);
      expect(highlighted(track, Duration.zero, Duration.zero), isNull);
      expect(
        ayahTimes([
          [1, 0, 50],
        ], 1),
        isEmpty,
      );
      expect(
        ayahTimes([
          [0, 1, 20, 50],
          [1, 2, 10, 80],
        ], 2),
        isEmpty,
      );
    },
  );
  test('no client URL fallback and no requests for unconfigured builds', () {
    for (final url in [
      'http://example.org/reader/prelive/',
      'https://example.org/',
      'https://user@example.org/reader/production/',
    ]) {
      expect(FoundationApi.base(url), isEmpty);
    }
    expect(
      () => FoundationApi(Dio()).get('chapters'),
      throwsA(Failure.configuration),
    );
  });
}

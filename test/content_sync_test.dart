import 'dart:convert';

import 'package:al_furqan/Feature/data/reader/foundation_repository.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/sync.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'synthetic.dart';

class _LocalCatalog extends FoundationRepository {
  _LocalCatalog(super.api, super.store, {required super.sync});
  @override
  Future<List<Chapter>> chapters() async => decodeChapters(syntheticChapters());
}

class _Bootstrap extends ContentSync {
  _Bootstrap(super.api, super.store);
  final resources = <Resource>[];

  @override
  Future<void> ensure(Resource r) async {
    resources.add(r);
  }

  @override
  Future<bool> available(Resource r) async => resources.contains(r);

  @override
  Future<Leaf?> page(int n, {Resource edition = layout}) async {
    if (!resources.contains(core) || !resources.contains(edition)) return null;
    return decodePage(envelope(fixture(n)), n).copyWith(mushaf: edition.id);
  }
}

void main() {
  test('reader has a valid HTTPS endpoint without build flags', () {
    const configured = bool.hasEnvironment('READER_URL');
    if (!configured) {
      final url = FoundationApi.base(FoundationApi.endpoint);
      expect(url, isNotEmpty);
      expect(Uri.parse(url).path, '/reader/production/');
    }
  });

  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late SqliteStore store;
  setUp(() => store = SqliteStore(path: inMemoryDatabasePath));
  tearDown(() => store.close());
  test(
    'layout import reports real batch counts and skips a fresh cache',
    () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://demo.invalid/reader/production/'),
      );
      final api = FoundationApi(dio);
      addTearDown(api.close);
      final sync = ContentSync(api, store);
      final updates = <Preparation?>[];
      final subscription = sync.progress.listen(
        (event) => updates.add(event.value),
      );
      addTearDown(subscription.cancel);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            r.onReceiveProgress?.call(200000, -1);
            h.resolve(
              Response<String>(
                requestOptions: r,
                statusCode: 200,
                data: jsonEncode({
                  'data': {
                    'group': layout.group,
                    'id': layout.id,
                    'checkpoint': 'demo',
                    'changes': [
                      {
                        'op': 'replace',
                        'rows': [
                          for (int i = 1; i <= Mushaf.last; i++) ...[
                            {'id': i, 'record_type': 'mushaf_page'},
                            {
                              'id': i,
                              'record_type': 'mushaf_word',
                              'page_number': i,
                              'text': 'Test',
                              'word_id': i,
                            },
                          ],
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
      await sync.ensure(layout);
      await sync.ensure(layout);
      await sync.closeProgress();
      expect(
        updates.whereType<Preparation>().map((p) => p.step).toSet().toList(),
        [
          PreparationStep.downloadLayout,
          PreparationStep.checkLayout,
          PreparationStep.saveLayout,
        ],
      );
      expect(updates[1]?.bytes, 200000);
      expect(
        updates
            .whereType<Preparation>()
            .map((p) => p.fraction)
            .whereType<double>(),
        [0, 500 / 1208, 1000 / 1208, 1],
      );
      expect(updates.last, isNull);
    },
  );
  test('opening uses only the complete first verse without the marker', () {
    final first = decodePage(envelope(fixture(1)), 1);
    expect(openingText(first), 'TEST1 TEST2 TEST3');
    expect(
      () => openingText(first.copyWith(words: first.words.take(2).toList())),
      throwsA(Failure.invalid),
    );
  });
  test(
    'first page waits for KFGQPC and explicit Uthmani choice survives restart',
    () async {
      final api = FoundationApi(Dio());
      addTearDown(api.close);
      final sync = _Bootstrap(api, store);
      final repo = FoundationRepository(api, store, sync: sync);
      await repo.restore();
      expect(repo.selectedMushaf, Mushaf.kfgqpc);
      expect((await repo.page(1)).mushaf, Mushaf.kfgqpc);
      expect(sync.resources, [core, (group: 'mushafs', id: Mushaf.kfgqpc)]);
      await repo.selectMushaf(Mushaf.id, 1);
      final restored = FoundationRepository(api, store, sync: sync);
      await restored.restore();
      expect(restored.selectedMushaf, Mushaf.id);
      expect((await restored.page(1)).mushaf, Mushaf.id);
    },
  );
  test(
    'offline edition changes survive cache clearing and repository restart',
    () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://demo.invalid/reader/production/'),
      );
      var calls = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            calls++;
            h.reject(DioException(requestOptions: r));
          },
        ),
      );
      final api = FoundationApi(dio);
      addTearDown(api.close);
      final sync = ContentSync(api, store);
      final repo = _LocalCatalog(api, store, sync: sync);
      const books = [
        (name: 'One', id: '8', language: 'demo', tafsir: false),
        (name: 'Two', id: '9', language: 'demo', tafsir: false),
        (name: 'Group', id: '8', language: 'demo', tafsir: true),
      ];
      for (final book in books) {
        final resource = (
          group: book.tafsir ? 'tafsirs' : 'translations',
          id: int.parse(book.id),
        );
        final delta = parseDelta(
          jsonEncode({
            'data': {
              'group': resource.group,
              'id': resource.id,
              'checkpoint': 'demo',
              'changes': [
                {
                  'op': 'replace',
                  'rows': [
                    if (book.tafsir)
                      for (final pair in [(3, '1:3'), (4, '2:1')])
                        {
                          'id': pair.$1,
                          'verse_key': pair.$2,
                          'text': pair.$1 == 3 ? 'Shared' : '',
                          'group_tafsir_id': 3,
                          'group_verse_key_from': '1:3',
                          'group_verse_key_to': '2:1',
                        },
                    for (int i = 1; i <= 2; i++)
                      {
                        'verse_key': '1:$i',
                        'id': i,
                        'text': book.tafsir && i == 2
                            ? ''
                            : '<p>${book.name}<sup foot_note=42>1</sup></p>',
                        if (book.tafsir) ...{
                          'group_tafsir_id': 1,
                          'group_verse_key_from': '1:1',
                          'group_verse_key_to': '1:2',
                        },
                      },
                  ],
                },
              ],
            },
          }),
          resource,
        );
        await store.access(
          (db) => db.transaction(
            (txn) => applyDelta(
              txn,
              sync.scope(resource),
              resource,
              delta,
              DateTime.now().millisecondsSinceEpoch,
            ),
          ),
        );
        await repo.notes(1, book);
      }
      await store.write('online:demo', 'demo');
      expect(await repo.cacheBytes(), greaterThan(0));
      await repo.cacheBytes(clear: true);
      expect(await store.read('online:demo'), isNull);
      final offline = _LocalCatalog(api, store, sync: ContentSync(api, store));
      expect(
        await offline.downloadedEditions(false),
        unorderedEquals(books.take(2)),
      );
      expect(await offline.downloadedEditions(true), [books.last]);
      for (final book in books.reversed) {
        final chapter = (await offline.chapters()).first;
        expect(
          await offline.downloadedNote(chapter, (surah: 1, ayah: 2), book),
          book.tafsir ? '1:1–1:2\nGroup¹' : '${book.name}¹',
        );
        final entries = await offline.notes(1, book);
        expect(
          entries[(surah: 1, ayah: 2)],
          book.tafsir ? '1:1–1:2\nGroup¹' : '${book.name}¹',
        );
      }
      final next = (await offline.chapters())[1];
      const ref = (surah: 2, ayah: 1);
      expect(
        await offline.downloadedNote(next, ref, books.last),
        '1:3–2:1\nShared',
      );
      expect(await offline.notes(2, books.last), {ref: '1:3–2:1\nShared'});
      expect(await offline.downloadedNote(next, ref, books.first), isNull);
      expect(calls, 0);
    },
  );
  test('a missing parent cannot supply another tafsir entry', () {
    expect(
      () => decodeNotes(
        {
          'group': 'tafsirs',
          'id': 8,
          'rows': [
            {
              'id': 2,
              'verse_key': '1:2',
              'text': '',
              'group_tafsir_id': 1,
              'group_verse_key_from': '1:1',
              'group_verse_key_to': '1:2',
            },
          ],
        },
        decodeChapters(syntheticChapters()).first,
        (name: 'Test', id: '8', language: 'demo', tafsir: true),
      ),
      throwsA(Failure.invalid),
    );
  });
  test('a synced page loads in an isolate while SQLite stays open', () async {
    final api = FoundationApi(Dio());
    addTearDown(api.close);
    final sync = ContentSync(api, store);
    const common = {'verse_id': 1, 'char_type_name': 'word'};
    await store.access((db) async {
      Future<void> insert(Resource resource, String kind, Json payload) async {
        await db.insert('resources', {
          'scope': sync.scope(resource),
          'kind': kind,
          'k': '1',
          'loc': 1,
          'link': 1,
          'payload': jsonEncode(payload),
        });
      }

      await insert(core, 'word', {
        ...common,
        'verse_key': '1:1',
        'position': 1,
      });
      await insert(layout, 'mushaf_word', {
        ...common,
        'position_in_verse': 1,
        'position_in_page': 1,
        'line_number': 1,
        'text': 'Demo',
      });
      for (final kind in ['juz', 'hizb']) {
        await insert(core, kind, {
          'first_verse_id': 1,
          'last_verse_id': 1,
          'verse_mapping': {'1': '1-1'},
          '${kind}_number': 1,
        });
      }
    });
    expect((await sync.page(1))?.words.single.text, 'Demo');
  });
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
            (id: 5, name: 'Test', style: null),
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
    const voice = (id: 5, name: 'demo', style: null);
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
        (id: 5, name: 'test', style: null),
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

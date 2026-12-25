import 'dart:io';

import 'package:al_furqan/Feature/data/reader/audio_library.dart';
import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/sync.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'synthetic.dart';

class _Catalog extends ContentSync {
  _Catalog(super.api, super.store);
  int length = 15;
  @override
  Future<List<Json>> rows(Resource r, String kind, [int? loc]) async => [
    for (var i = length; i > 0; i--)
      {
        'recitation_id': r.id,
        'id': loc! * 100 + i,
        'verse_key': '$loc:$i',
        'url': 'demo/$loc/$i.mp3',
      },
  ];
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late LocalAudioLibrary library;
  late _Catalog catalog;
  late Directory dir;
  late Dio http;
  late List<String> requests;
  var corrupt = false;
  const first = (id: 1, name: 'Demo', style: 'A');
  const second = (id: 2, name: 'Demo', style: 'B');
  final chapters = decodeChapters(syntheticChapters());
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('demo-audio');
    requests = [];
    corrupt = false;
    http = Dio();
    http.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request.uri.path);
          final bytes = corrupt ? [0, 0, 0, 0] : [73, 68, 51, 1];
          handler.resolve(
            Response<ResponseBody>(
              requestOptions: request,
              statusCode: 200,
              data: ResponseBody.fromBytes(bytes, 200),
            ),
          );
        },
      ),
    );
    catalog = _Catalog(
      FoundationApi(Dio()),
      SqliteStore(path: inMemoryDatabasePath),
    );
    library = LocalAudioLibrary(
      catalog,
      http: http,
      directory: () async => dir,
    );
  });
  tearDown(() async {
    library.close();
    catalog.api.close();
    await catalog.store.close();
    await dir.delete(recursive: true);
  });
  test(
    'legacy files resolve the reciter from a cached response envelope',
    () async {
      await library.download(first, chapters.first, (_) {});
      await catalog.store.access((db) => db.delete('items'));
      await catalog.store.write(
        'online:recitations',
        '{"data":{"recitations":[{"id":1,"reciter_name":"Demo","style":"A"}]}}',
      );
      expect((await library.inventory()).values.single.voice, first);
      await catalog.store.cacheBytes(clear: true);
      expect((await library.inventory()).values.single.voice, first);
    },
  );
  test(
    'saves the full ordered surah once and deletes per chapter or voice',
    () async {
      final progress = <int>[];
      await library.download(first, chapters.first, progress.add);
      expect(progress, List.generate(15, (i) => i + 1));
      expect(requests.first, '/demo/1/1.mp3');
      await library.download(first, chapters.first, (_) {});
      expect(requests, hasLength(15));
      await library.download(first, chapters[1], (_) {});
      await library.download(second, chapters.first, (_) {});
      library.close();
      library = LocalAudioLibrary(catalog, directory: () async => dir);
      expect(await library.inventory(), hasLength(3));
      await library.remove(first.id, surah: 1);
      expect(await library.inventory(), hasLength(2));
      await library.remove(first.id);
      expect(await library.inventory(), {
        (voice: 2, surah: 1): (voice: second, count: 15),
      });
    },
  );
  test(
    'cancel retains verified files and resumes without duplicates',
    () async {
      await expectLater(
        library.download(first, chapters.first, (n) {
          if (n == 3) library.cancel();
        }),
        throwsA(Failure.cancelled),
      );
      expect((await library.inventory()).values.single.count, 3);
      await library.download(first, chapters.first, (_) {});
      expect(requests, hasLength(15));
      expect((await library.inventory()).values.single.count, 15);
    },
  );
  test('rejects missing metadata and malformed audio without leaving partial files', () async {
    catalog.length = 14;
    await expectLater(
      library.download(first, chapters.first, (_) {}),
      throwsA(Failure.unavailable),
    );
    expect(requests, isEmpty);
    catalog.length = 15;
    corrupt = true;
    await expectLater(
      library.download(first, chapters.first, (_) {}),
      throwsA(Failure.audio),
    );
    expect(await library.inventory(), isEmpty);
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });
}

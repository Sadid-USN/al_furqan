import 'dart:convert';
import 'dart:io';

import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/sync.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/extensions/dio_extension.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:dio/io.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HTTPS reader returns the complete chapter catalog', () async {
    const endpoint = String.fromEnvironment('READER_URL');
    const ca = String.fromEnvironment('READER_TEST_CA');
    final base = FoundationApi.base(endpoint);
    if (base.isEmpty) throw ArgumentError('Missing HTTPS reader address');
    final client = DioX.setupDio(serverUrl: base, interceptors: const []);
    if (ca.isNotEmpty && Uri.parse(base).host == 'localhost') {
      final context = SecurityContext()..setTrustedCertificates(ca);
      client.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () => HttpClient(context: context),
      );
    }
    final api = FoundationApi(client);
    try {
      final chapters = decodeChapters(
        envelope(jsonDecode(await api.get('chapters'))),
      );
      expect(chapters, hasLength(Mushaf.surahs));
      stdout.writeln('HTTPS reader verified: ${chapters.length} chapters');
      if (const bool.fromEnvironment('CHECK_BOOTSTRAP')) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        final store = SqliteStore(path: inMemoryDatabasePath);
        final sync = ContentSync(api, store);
        final steps = <PreparationStep>{};
        final sub = sync.progress.listen((event) {
          if (event.value case final value?) steps.add(value.step);
        });
        try {
          const edition = (group: 'mushafs', id: Mushaf.defaultId);
          await sync.ensure(core);
          await sync.ensure(edition);
          expect((await sync.page(1, edition: edition))?.number, 1);
          expect(steps.toList(), PreparationStep.values);
        } finally {
          await sub.cancel();
          await sync.closeProgress();
          await store.close();
        }
      }
    } finally {
      api.close();
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}

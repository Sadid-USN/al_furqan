import 'dart:convert';
import 'dart:io';

import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/presentation/reader/diagnostics.dart';
import 'package:talker/talker.dart';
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
    const endpoint = FoundationApi.endpoint;
    const ca = String.fromEnvironment('READER_TEST_CA');
    final base = FoundationApi.base(endpoint);
    if (base.isEmpty) throw ArgumentError('Missing HTTPS reader address');
    final diagnostics = ReaderDiagnostics();
    final client = DioX.setupDio(
      serverUrl: base,
      interceptors: [diagnostics.networkLogger()],
    );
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
      expect(diagnostics.history.first.key, TalkerKey.httpRequest);
      expect(diagnostics.history.last.key, TalkerKey.httpResponse);
      expect(diagnostics.history.last.message, startsWith('GET chapters 200'));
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
          await sync.ensure(core);
          for (final id in Mushaf.supported) {
            final edition = (group: 'mushafs', id: id);
            await sync.ensure(edition);
            expect((await sync.page(1, edition: edition))?.number, 1);
            final index = await sync.verseCatalog(edition);
            final starts = <Verse, int>{};
            for (var n = Mushaf.first; n <= Mushaf.last; n++) {
              final page = await sync.page(n, edition: edition);
              for (final ref in page!.refs) {
                starts.putIfAbsent(ref, () => n);
              }
            }
            expect(index.map((h) => h.ref), orderedEquals(starts.keys));
            for (final hit in index) {
              expect(hit.page, starts[hit.ref], reason: hit.ref.key);
            }
            expect(
              index.length,
              chapters.fold<int>(0, (sum, c) => sum + c.count),
            );
            for (final hit in [
              index.first,
              VerseHit.find(index, '٢:٢٥٥').single,
              index[index.length ~/ 2],
              index.last,
            ]) {
              expect(VerseHit.find(index, hit.ref.key).single.ref, hit.ref);
              expect(VerseHit.find(index, hit.text), contains(hit));
              final leaf = await sync.page(hit.page, edition: edition);
              expect(leaf!.refs, contains(hit.ref));
            }
            stdout.writeln('Verified ${index.length} verses for Mushaf $id');
          }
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

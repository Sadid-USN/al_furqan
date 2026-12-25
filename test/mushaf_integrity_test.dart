import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/sync.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _ReadOnlyStore extends SqliteStore {
  _ReadOnlyStore(this.database);
  final Database database;
  @override
  Future<T> access<T>(Future<T> Function(Database db) action) =>
      action(database);
}

void main() {
  const path = String.fromEnvironment('READER_AUDIT_DB');
  for (final id in Mushaf.supported) {
    test(
      'validate every synchronized page of mushaf $id',
      () async {
        sqfliteFfiInit();
        final db = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(readOnly: true),
        );
        addTearDown(db.close);
        final scopes = await db.query(
          'checkpoints',
          columns: ['scope'],
          where: 'scope LIKE ?',
          whereArgs: ['%/production/mushafs/$id'],
          orderBy: 'updated DESC',
          limit: 1,
        );
        final scope = scopes.single['scope'] as String;
        final api = FoundationApi(
          Dio(
            BaseOptions(
              baseUrl: scope.substring(0, scope.length - 'mushafs/$id'.length),
            ),
          ),
        );
        addTearDown(api.close);
        final sync = ContentSync(api, _ReadOnlyStore(db));
        final edition = (group: layout.group, id: id);
        final chapters = (await sync.chapters(edition: edition))!;
        final failed = <int>[];
        final quarters = <int>{};
        final titles = <int>[];
        final openings = <int>[];
        final verses = <Verse>[];
        for (var n = Mushaf.first; n <= Mushaf.last; n++) {
          try {
            final page = await sync.page(n, edition: edition);
            if (page == null) {
              failed.add(n);
              continue;
            }
            expect(page.mushaf, id);
            expect(
              page.tajweed.keys,
              orderedEquals(page.words.where((w) => !w.end)),
              reason: 'tajweed page $n',
            );
            expect(page.quarter, isNotNull, reason: 'page $n');
            quarters.addAll(page.rubElHizb);
            final wordLines = page.words.map((word) => word.line).toSet();
            expect(wordLines.containsAll(page.centeredLines), isTrue);
            final occupied = {
              ...wordLines,
              ...page.titles.keys,
              ...page.openings.keys,
            };
            expect(occupied, {
              for (int line = 1; line <= occupied.length; line++) line,
            }, reason: 'page $n');
            final lines = page.titles.keys.toList()..sort();
            for (final line in lines) {
              final chapter = page.titles[line]!;
              titles.add(chapter);
              expect(
                chapters[chapter - 1].start,
                line > page.words.last.line ? n + 1 : n,
                reason: 'page $n',
              );
            }
            for (final line in page.openings.keys.toList()..sort()) {
              final first = page.words.firstWhere((word) => word.line > line);
              expect(first.ref.ayah, 1, reason: 'page $n');
              expect(first.position, 1, reason: 'page $n');
              openings.add(first.ref.surah);
            }
            verses.addAll(page.words.where((w) => w.end).map((w) => w.ref));
          } on Failure {
            failed.add(n);
          }
        }
        expect(failed, isEmpty);
        expect(quarters, {for (int q = 1; q <= Mushaf.quarters; q++) q});
        expect(titles, chapters.map((c) => c.number));
        expect(
          openings,
          chapters.where((c) => c.bismillahPre).map((c) => c.number),
        );
        expect(verses, [
          for (final c in chapters)
            for (int i = 1; i <= c.count; i++) (surah: c.number, ayah: i),
        ]);
      },
      skip: path.isEmpty
          ? 'Provide a read-only Content Sync database via READER_AUDIT_DB'
          : false,
      timeout: const Timeout(Duration(minutes: 4)),
    );
  }
}

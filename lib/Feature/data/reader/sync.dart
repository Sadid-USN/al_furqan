import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:sqflite/sqflite.dart';

import '../../../core/reader/foundation.dart';
import '../../domain/reader/reader.dart';
import 'storage.dart';
import 'recording_files.dart';
import 'contract.dart';

typedef Resource = ({String group, int id});
const core = (group: 'quran_core', id: 1);
const layout = (group: 'mushafs', id: Mushaf.id);

Json parseDelta(String raw, Resource r) => checked(() {
  final delta = envelope(jsonDecode(raw));
  if (delta['group'] != r.group || delta['id'] != r.id) throw Failure.invalid;
  requiredText(delta['checkpoint']);
  for (final c in (delta['changes'] as List).cast<Json>()) {
    switch (c['op']) {
      case 'replace':
        if ((c['rows'] as List).isEmpty) throw Failure.invalid;
      case 'put':
        if (c['data']['id'].toString() != requiredText(c['key'])) {
          throw Failure.invalid;
        }
        c['rows'] = [c['data']];
      case 'delete':
        requiredText(c['kind']);
        requiredText(c['key']);
        continue;
      case 'remove':
        continue;
      default:
        throw Failure.invalid;
    }
    c['rows'] = (c['rows'] as List).cast<Json>().map((row) {
      final kind = requiredText(
        row['record_type'] ??
            c['kind'] ??
            switch (r.group) {
              'translations' => 'translation',
              'tafsirs' => 'tafsir',
              _ => null,
            },
      );
      if (c['kind'] != null && kind != c['kind'] ||
          row['resource_id'] != null && row['resource_id'] != r.id ||
          row['mushaf_id'] != null && row['mushaf_id'] != r.id) {
        throw Failure.invalid;
      }
      final key = identifier(row['id']).toString();
      final loc = switch (kind) {
        'translation' ||
        'tafsir' ||
        'audio_file' => reference(row['verse_key']).surah,
        'mushaf_word' || 'mushaf_line' => identifier(row['page_number']),
        _ => row['chapter_id'] as int?,
      };
      if (kind == 'mushaf_word') {
        identifier(row['word_id']);
        requiredText(row['text']);
      }
      if (kind == 'tafsir' && (row['text'] == null || row['text'] == '')) {
        identifier(row['group_tafsir_id']);
        reference(row['group_verse_key_from']);
        reference(row['group_verse_key_to']);
      } else if (kind == 'translation' || kind == 'tafsir') {
        requiredText(row['text']);
      }
      if (kind == 'audio_file' && row['recitation_id'] != r.id) {
        throw Failure.invalid;
      }
      return {
        'kind': kind,
        'k': key,
        'loc': loc,
        'link': kind == 'word'
            ? reference(row['verse_key']).ayah
            : row['word_id'],
        'payload': jsonEncode(row),
      };
    }).toList();
    c.remove('data');
  }
  return delta;
});

// Keep the isolate closure independent of the database and progress callbacks.
Future<Json> _parseInBackground(String raw, Resource r) =>
    Isolate.run(() => parseDelta(raw, r));

class ContentSync {
  ContentSync(this.api, this.store);
  final _progress =
      StreamController<({Resource resource, Preparation? value})>.broadcast();
  Stream<({Resource resource, Preparation? value})> get progress =>
      _progress.stream;
  Future<void> closeProgress() => _progress.close();
  void _report(Resource r, Preparation? value) {
    if (!_progress.isClosed) _progress.add((resource: r, value: value));
  }

  int _revision = 0;
  int get revision => _revision;
  final FoundationApi api;
  final SqliteStore store;
  final _pending = <Resource, Future<void>>{};
  String scope(Resource r) => '${api.client.options.baseUrl}${r.group}/${r.id}';
  Future<void> ensure(Resource r) => _pending[r] ??= _run(r).whenComplete(() {
    _pending.remove(r);
  });
  Future<void> _run(Resource r) async {
    final key = scope(r);
    final saved = await store.access(
      (db) => db.query('checkpoints', where: 'scope=?', whereArgs: [key]),
    );
    final old = saved.firstOrNull;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (old != null &&
        now - (old['updated'] as int) <
            const Duration(days: 6).inMilliseconds) {
      return;
    }
    final preparing = old == null && (r == core || r.group == 'mushafs');
    void report(PreparationStep step, {int bytes = 0, double? fraction}) {
      if (preparing) _report(r, (step: step, bytes: bytes, fraction: fraction));
    }

    final download = r == core
        ? PreparationStep.downloadText
        : PreparationStep.downloadLayout;
    final save = r == core
        ? PreparationStep.saveText
        : PreparationStep.saveLayout;
    const updateBytes = 128 * 1024;
    var last = 0;
    try {
      report(download);
      final raw = await api.get(
        'sync/${r.group}/${r.id}',
        checkpoint: old?['token'] as String?,
        onReceive: !preparing
            ? null
            : (received, total) {
                if (received >= last &&
                    received - last < updateBytes &&
                    received != total) {
                  return;
                }
                last = received;
                // A compressed stream can have an unknown or compressed Content-Length.
                report(download, bytes: received);
              },
      );
      report(
        r == core ? PreparationStep.checkText : PreparationStep.checkLayout,
      );
      final delta = await _parseInBackground(raw, r);
      report(save, fraction: 0);
      await store.access(
        (db) => db.transaction((txn) async {
          await applyDelta(
            txn,
            key,
            r,
            delta,
            now,
            onBatch: preparing
                ? (fraction) => report(save, fraction: fraction)
                : null,
          );
          if (r.group == 'recitations' &&
              old != null &&
              (delta['changes'] as List).isNotEmpty) {
            await RecordingFiles.reconcile(r.id, (id) async {
              final rows = await txn.query(
                'resources',
                columns: ['payload'],
                where: 'scope=? AND kind=? AND k=?',
                whereArgs: [key, 'audio_file', id],
              );
              return rows.isEmpty
                  ? null
                  : jsonDecode(rows.single['payload'] as String) as Json;
            });
          }
        }),
      );
      if ((delta['changes'] as List).isNotEmpty) _revision++;
    } finally {
      if (preparing) _report(r, null);
    }
  }

  Future<List<Json>> rows(Resource r, String kind, [int? loc]) async {
    final result = await store.access(
      (db) => db.query(
        'resources',
        columns: ['payload'],
        where: 'scope=? AND kind=?${loc == null ? '' : ' AND loc=?'}',
        whereArgs: [scope(r), kind, ?loc],
      ),
    );
    return result
        .map((row) => jsonDecode(row['payload'] as String) as Json)
        .toList();
  }

  Future<bool> available(Resource resource) => store.access((db) async {
    final rows = await db.rawQuery(
      'SELECT 1 FROM checkpoints c WHERE scope=? AND EXISTS (SELECT 1 FROM resources r WHERE r.scope=c.scope)',
      [scope(resource)],
    );
    return rows.isNotEmpty;
  });

  Future<int> wordCount(Verse ref) async {
    final values = await store.access(
      (db) => db.query(
        'resources',
        columns: ['payload'],
        where: 'scope=? AND kind=? AND loc=? AND link=?',
        whereArgs: [scope(core), 'word', ref.surah, ref.ayah],
      ),
    );
    return values
        .where(
          (row) =>
              jsonDecode(row['payload'] as String)['char_type_name'] == 'word',
        )
        .length;
  }

  Future<Leaf?> page(int n, {Resource edition = layout}) async {
    final records = await store.access(
      (db) => db.rawQuery(
        'SELECT m.payload AS layout,w.payload AS word FROM resources m LEFT JOIN resources w ON w.scope=? AND w.kind=? AND w.k=CAST(m.link AS TEXT) WHERE m.scope=? AND m.kind=? AND m.loc=?',
        [scope(core), 'word', scope(edition), 'mushaf_word', n],
      ),
    );
    if (records.isEmpty || records.any((r) => r['word'] == null)) return null;
    final lines = await rows(edition, 'mushaf_line', n);
    // Content Sync supplies the line placement, often without a text field.
    // Use the complete first ayah of this same edition, excluding its marker.
    final emptyOpenings = lines.where(
      (line) => line['line_type'] == 'bismillah' && line['text'] == null,
    );
    if (n != Mushaf.first && emptyOpenings.isNotEmpty) {
      final first = await page(Mushaf.first, edition: edition);
      if (first != null) {
        final text = openingText(first);
        for (final row in emptyOpenings) {
          row['text'] = text;
        }
      }
    }
    final divisions = <String, List<Json>>{
      for (final name in ['juz', 'hizb', 'rub_el_hizb'])
        name: await rows(core, name),
    };
    return _assembleInBackground(n, records, lines, divisions, edition.id);
  }
}

String openingText(Leaf first) {
  const ref = (surah: 1, ayah: 1);
  final words = first.words.takeWhile((w) => w.ref == ref).toList();
  if (first.number != Mushaf.first ||
      words.length < 2 ||
      words.first.position != 1 ||
      !words.last.end) {
    throw Failure.invalid;
  }
  return words.where((w) => !w.end).map((w) => w.text).join(' ');
}

// Keep the isolate closure outside the query scope so it cannot capture SQLite.
Future<Leaf> _assembleInBackground(
  int n,
  List<Map<String, Object?>> records,
  List<Json> lines,
  Map<String, List<Json>> divisions,
  int mushaf,
) => Isolate.run(() => assemble(n, records, lines, divisions, mushaf: mushaf));

Future<void> applyDelta(
  Transaction txn,
  String key,
  Resource r,
  Json delta,
  int now, {
  void Function(double)? onBatch,
}) async {
  const batchSize = 500;
  final changes = (delta['changes'] as List).cast<Json>();
  final total = onBatch == null
      ? 0
      : changes.fold<int>(0, (n, c) => n + ((c['rows'] as List?)?.length ?? 0));
  var processed = 0;
  bool removed = false;
  for (final change in changes) {
    final op = change['op'];
    if (op == 'replace' || op == 'remove') {
      await txn.delete('resources', where: 'scope=?', whereArgs: [key]);
      removed = op == 'remove';
      if (removed) continue;
    }
    if (op == 'delete') {
      await txn.delete(
        'resources',
        where: 'scope=? AND kind=? AND k=?',
        whereArgs: [key, change['kind'], change['key']],
      );
      continue;
    }
    final rows = change['rows'] as List;
    for (var i = 0; i < rows.length; i += batchSize) {
      final batch = txn.batch();
      for (final row in rows.skip(i).take(batchSize).cast<Json>()) {
        batch.insert(
          'resources',
          {'scope': key, ...row},
          conflictAlgorithm: op == 'put'
              ? ConflictAlgorithm.replace
              : ConflictAlgorithm.abort,
        );
      }
      await batch.commit(noResult: true);
      if (total > 0) {
        processed += (rows.length - i).clamp(0, batchSize);
        onBatch?.call(processed / total);
      }
    }
  }
  if ((r == core || r.group == 'mushafs') &&
      (delta['changes'] as List).isNotEmpty) {
    final prefix = key.substring(
      0,
      key.length - r.group.length - r.id.toString().length - 1,
    );
    await txn.delete(
      'online',
      where: 'instr(id,?)=1',
      whereArgs: ['online:$prefix'],
    );
  }
  if (!removed) {
    final counts = await txn.rawQuery(
      'SELECT kind,COUNT(*) AS n FROM resources WHERE scope=? GROUP BY kind',
      [key],
    );
    final byKind = {for (final row in counts) row['kind']: row['n']};
    final expected = switch (r.group) {
      'quran_core' => {
        'chapter': 114,
        'verse': 6236,
        'word': 83665,
        'juz': 30,
        'hizb': Mushaf.hizbs,
        'rub_el_hizb': Mushaf.quarters,
      },
      'mushafs' => {'mushaf_page': Mushaf.last},
      _ => <String, int>{},
    };
    if (counts.isEmpty ||
        expected.entries.any((e) => byKind[e.key] != e.value)) {
      throw Failure.invalid;
    }
    if (r.group == 'mushafs') {
      final pages = await txn.rawQuery(
        "SELECT COUNT(DISTINCT loc) FROM resources WHERE scope=? AND kind='mushaf_word' AND loc BETWEEN 1 AND ?",
        [key, Mushaf.last],
      );
      if (Sqflite.firstIntValue(pages) != Mushaf.last) throw Failure.invalid;
    }
  }
  await txn.insert('checkpoints', {
    'scope': key,
    'token': delta['checkpoint'],
    'updated': now,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}

Leaf assemble(
  int n,
  List<Map<String, Object?>> records,
  List<Json> lines,
  Map<String, List<Json>> divisions, {
  int mushaf = Mushaf.id,
}) => checked(() {
  final refs = <int, Verse>{};
  final words = records.map((record) {
    final w = jsonDecode(record['word'] as String) as Json;
    final m = jsonDecode(record['layout'] as String) as Json;
    if (m['verse_id'] != w['verse_id'] ||
        m['position_in_verse'] != w['position'] ||
        m['char_type_name'] != w['char_type_name']) {
      throw Failure.invalid;
    }
    refs[identifier(w['verse_id'])] = reference(w['verse_key']);
    return {
      'verse_key': w['verse_key'],
      'position': w['position'],
      'line_number': m['line_number'],
      'text_uthmani': m['text'],
      'text_uthmani_tajweed': w['text_uthmani_tajweed'],
      'char_type_name': w['char_type_name'],
      'order': identifier(m['position_in_page']),
    };
  }).toList()..sort((a, b) => (a['order'] as int).compareTo(b['order'] as int));
  for (var i = 0; i < words.length; i++) {
    if (words[i]['order'] != i + 1) throw Failure.invalid;
  }
  return decodePage(
    {
      'page': n,
      'mushaf': mushaf,
      'total_words': words.length,
      'words': words,
      'lines': lines
          .where(
            (l) =>
                l['line_type'] == 'surah_name' ||
                l['line_type'] == 'center' ||
                l['line_type'] == 'bismillah' && l['text'] != null,
          )
          .toList(),
      for (final e in divisions.entries)
        if (e.key != 'rub_el_hizb' || e.value.isNotEmpty)
          e.key: divisionNumbers(e.key, e.value, refs),
    },
    n,
    mushaf: mushaf,
  );
});

List<int> divisionNumbers(String kind, List<Json> rows, Map<int, Verse> refs) =>
    checked(() {
      final result = <int>{};
      for (final entry in refs.entries) {
        final match = rows
            .where(
              (row) =>
                  entry.key >= identifier(row['first_verse_id']) &&
                  entry.key <= identifier(row['last_verse_id']),
            )
            .single;
        final ref = entry.value;
        final mapping = match['verse_mapping'] as Json;
        final range = requiredText(mapping[ref.surah.toString()]).split('-');
        if (range.length > 2 ||
            ref.ayah < int.parse(range.first) ||
            ref.ayah > int.parse(range.last)) {
          throw Failure.invalid;
        }
        result.add(identifier(match['${kind}_number']));
      }
      return result.toList()..sort();
    });

extension OfflineIndex on ContentSync {
  Future<List<Resource>> tracked() async {
    await store.access(
      (db) => db.delete(
        'online',
        where: 'expires<=?',
        whereArgs: [DateTime.now().millisecondsSinceEpoch],
      ),
    );
    final prefix = api.client.options.baseUrl;
    final keys = await store.access(
      (db) => db.query('checkpoints', columns: ['scope']),
    );
    return [
      for (final key
          in keys
              .map((e) => e['scope'] as String)
              .where((s) => s.startsWith(prefix)))
        (
          group: key.substring(prefix.length).split('/').first,
          id: int.parse(key.split('/').last),
        ),
    ];
  }

  Future<List<Chapter>?> chapters({Resource edition = layout}) async {
    final chapters = await rows(core, 'chapter');
    if (chapters.isEmpty) return null;
    final ranges = await store.access(
      (db) => db.rawQuery(
        "SELECT w.loc AS chapter,MIN(m.loc) AS first,MAX(m.loc) AS last FROM resources w JOIN resources m ON w.k=CAST(m.link AS TEXT) WHERE w.scope=? AND w.kind='word' AND m.scope=? AND m.kind='mushaf_word' GROUP BY w.loc",
        [scope(core), scope(edition)],
      ),
    );
    if (ranges.length != Mushaf.surahs) return null;
    chapters.sort((a, b) => identifier(a['id']).compareTo(identifier(b['id'])));
    for (final row in ranges) {
      chapters[identifier(row['chapter']) - 1]['pages'] = [
        row['first'],
        row['last'],
      ];
    }
    return decodeChapters({'chapters': chapters});
  }
}

extension SyncedVerseCatalog on ContentSync {
  Future<List<VerseHit>> verseCatalog(Resource edition) async {
    final rows = await store.access(
      (database) => database.transaction((db) async {
        // Older Android SQLite builds may lack JSON1. The canonical text
        // and page lookup are available independently of alternate spelling.
        const pages = """
        FROM resources m JOIN resources w ON w.k=CAST(m.link AS TEXT)
        WHERE w.scope=? AND w.kind='word'
          AND m.scope=? AND m.kind='mushaf_word'
      """;
        final args = [scope(core), scope(edition)];
        List<Map<String, Object?>> locations;
        try {
          locations = await db.rawQuery("""
          SELECT chapter,ayah,MIN(page) AS page,group_concat(spelling,' ') AS spelling
          FROM (
            SELECT w.loc AS chapter,w.link AS ayah,m.loc AS page,
              json_extract(w.payload,'\$.text_imlaei') AS spelling
            $pages
            ORDER BY w.loc,w.link,json_extract(w.payload,'\$.position')
          ) GROUP BY chapter,ayah
        """, args);
        } on DatabaseException catch (e) {
          if (!e.toString().contains('no such function: json_extract')) rethrow;
          locations = await db.rawQuery("""
          SELECT w.loc AS chapter,w.link AS ayah,MIN(m.loc) AS page
          $pages GROUP BY w.loc,w.link
        """, args);
        }
        final verses = await db.query(
          'resources',
          columns: ['payload'],
          where: 'scope=? AND kind=?',
          whereArgs: [scope(core), 'verse'],
          orderBy: 'CAST(k AS INTEGER)',
        );
        return (locations, verses);
      }),
    );
    return _indexVerses(rows.$1, rows.$2);
  }
}

Future<List<VerseHit>> _indexVerses(
  List<Map<String, Object?>> locations,
  List<Map<String, Object?>> verses,
) => Isolate.run(
  () => checked(() {
    if (verses.isEmpty || locations.isEmpty) throw Failure.unavailable;
    final pages = {
      for (final row in locations)
        (surah: identifier(row['chapter']), ayah: identifier(row['ayah'])): row,
    };
    if (pages.length != verses.length) throw Failure.invalid;
    return verses
        .map((row) {
          final v = jsonDecode(row['payload'] as String) as Json;
          final ref = reference(v['verse_key']);
          final location = pages.remove(ref) ?? (throw Failure.invalid);
          final page = identifier(location['page']);
          if (!Mushaf.valid(page)) throw Failure.invalid;
          return VerseHit(
            ref,
            page,
            requiredText(v['text_uthmani']),
            spelling: location['spelling'] as String?,
          );
        })
        .toList(growable: false);
  }),
);

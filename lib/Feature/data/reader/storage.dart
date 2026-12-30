import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:json_annotation/json_annotation.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/reader/reader.dart';
import 'contract.dart';

part 'storage.g.dart';

@JsonSerializable()
class SavedReader {
  final int page;
  final bool back, dark, informed;
  @JsonKey(defaultValue: false)
  final bool tajweed;
  @JsonKey(defaultValue: true)
  final bool bluetoothResume;
  final Set<int> marks;
  final Edition? edition;
  final Voice? voice;
  const SavedReader(
    this.page,
    this.back,
    this.dark,
    this.informed,
    this.marks,
    this.edition,
    this.voice, {
    this.tajweed = false,
    this.bluetoothResume = true,
  });
  factory SavedReader.fromJson(Json value) => _$SavedReaderFromJson(value);
  Json toJson() => _$SavedReaderToJson(this);
  Position get position {
    if (!Mushaf.valid(page) || marks.any((n) => !Mushaf.valid(n))) {
      throw Failure.invalid;
    }
    return Position(
      page: page,
      back: back,
      dark: dark,
      tajweed: tajweed,
      bluetoothResume: bluetoothResume,
      informed: informed,
      marks: marks,
      edition: edition,
      voice: voice,
    );
  }
}

abstract interface class ReaderStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> close();
}

class SqliteStore implements ReaderStore {
  SqliteStore({this.path = 'ummah_madinah.db'});
  final String path;
  Future<Database>? _db;
  Future<T> access<T>(Future<T> Function(Database db) action) async {
    try {
      final db = await (_db ??= openDatabase(
        path,
        version: 2,
        onUpgrade: (db, _, _) => _schema(db),
        onCreate: (db, _) async {
          await _schema(db);
          await db.execute(
            'CREATE TABLE items (id TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
        },
      ));
      return await action(db);
    } on DatabaseException {
      throw Failure.storage;
    } on FileSystemException {
      throw Failure.storage;
    }
  }

  Future<int> cacheBytes({bool clear = false}) => access(
    (db) => db.transaction((txn) async {
      if (clear) {
        await txn.delete('online');
        return 0;
      }
      final rows = await txn.rawQuery(
        'SELECT SUM(length(CAST(value AS BLOB))) FROM online',
      );
      return Sqflite.firstIntValue(rows) ?? 0;
    }),
  );

  @override
  Future<String?> read(String key) => access((db) async {
    final online = key.startsWith('online:');
    if (online) {
      await db.delete(
        'online',
        where: 'expires<=?',
        whereArgs: [DateTime.now().millisecondsSinceEpoch],
      );
    }
    final rows = await db.query(
      online ? 'online' : 'items',
      columns: ['value'],
      where: 'id=?',
      whereArgs: [key],
    );
    return rows.firstOrNull?['value'] as String?;
  });
  @override
  Future<void> write(String key, String value) => access(
    (db) => db.transaction((txn) async {
      final online = key.startsWith('online:');
      await txn.insert(online ? 'online' : 'items', {
        if (online)
          'expires': DateTime.now()
              .add(const Duration(days: 7))
              .millisecondsSinceEpoch,
        'id': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }),
  );
  @override
  Future<void> close() async {
    await (await _db)?.close();
  }
}

const _positionKey = 'qf:position';

extension SavePosition on ReaderStore {
  Future<Position> restore() async {
    final raw = await read(_positionKey);
    if (raw == null) {
      final old = await read('madinah:position');
      if (old == null) return const Position();
      return checked(
        () =>
            SavedReader.fromJson(jsonDecode(old) as Json).position
                .copyWith(edition: null, voice: null),
      );
    }
    return checked(
      () => SavedReader.fromJson(jsonDecode(raw) as Json).position,
    );
  }

  Future<void> save(Position p) => write(
    _positionKey,
    jsonEncode(
      SavedReader(
        p.page,
        p.back,
        p.dark,
        p.informed,
        p.marks,
        p.edition,
        p.voice,
        tajweed: p.tajweed,
        bluetoothResume: p.bluetoothResume,
      ),
    ),
  );
}

// The database filename remains stable for in-place upgrades.
Future<void> _schema(Database db) async {
  await db.execute(
    'CREATE TABLE resources(scope TEXT, kind TEXT, k TEXT, loc INTEGER, link INTEGER, payload TEXT NOT NULL, PRIMARY KEY(scope,kind,k))',
  );
  await db.execute('CREATE INDEX by_location ON resources(scope,kind,loc)');
  await db.execute(
    'CREATE TABLE checkpoints(scope TEXT PRIMARY KEY, token TEXT NOT NULL, updated INTEGER NOT NULL)',
  );
  await db.execute(
    'CREATE TABLE online(id TEXT PRIMARY KEY,value TEXT NOT NULL,expires INTEGER NOT NULL)',
  );
}

class LocalVerseHistory implements VerseHistoryStore {
  const LocalVerseHistory(this.store);
  final ReaderStore store;
  static const _key = 'qf:verse-search-history';

  @override
  Future<List<String>> recentQueries() async {
    final raw = await store.read(_key);
    if (raw == null) return const [];
    return checked(() => List<String>.from(jsonDecode(raw) as List));
  }

  @override
  Future<void> saveQueries(List<String> queries) =>
      store.write(_key, jsonEncode(queries));
}

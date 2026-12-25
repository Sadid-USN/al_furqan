// Debug-only entry point, no external data, no writes to the user's database.
import 'dart:convert';

import 'package:al_furqan/Feature/data/reader/foundation_repository.dart';
import 'package:al_furqan/Feature/data/reader/player.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/sync.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/foundation.dart';
import 'package:al_furqan/core/localization.dart';
import 'package:al_furqan/main.dart' show MyApp;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';

import 'synthetic.dart';

Future<void> main() async {
  if (!kDebugMode) throw StateError('Debug only');
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  final db = SqliteStore(path: inMemoryDatabasePath);
  final dio = Dio(BaseOptions(baseUrl: 'https://demo.invalid/reader/prelive/'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (r, h) {
        final page = int.tryParse(r.path.split('/').last);
        final data = switch (r.path) {
          'chapters' => syntheticChapters(),
          'translations' => {
            'translations': [
              {'id': 8, 'name': 'DEMO', 'language_name': 'TEST'},
            ],
          },
          'sync/translations/8' => {
            'group': 'translations',
            'id': 8,
            'checkpoint': 'test',
            'changes': [
              {
                'op': 'replace',
                'rows': [
                  for (int i = 1; i <= 15; i++)
                    {
                      'id': i,
                      'verse_key': '2:$i',
                      'text': 'DEMO · ${'Test ' * 16}',
                    },
                ],
              },
            ],
          },
          _ => null,
        };
        final response = r.path.startsWith('pages/') && page != null
            ? fixture(page)
            : data == null
            ? null
            : {'data': data};
        h.resolve(
          Response(
            requestOptions: r,
            statusCode: response == null ? 404 : 200,
            data: jsonEncode(response),
          ),
        );
      },
    ),
  );
  final api = FoundationApi(dio);
  final repo = FoundationRepository(api, db, sync: ContentSync(api, db));
  await repo.save(
    const Position(
      page: 3,
      informed: true,
      edition: (id: '8', language: 'TEST', name: 'DEMO', tafsir: false),
    ),
  );
  runApp(MyApp(repository: repo, createPlayer: ReaderPlayer.new));
}

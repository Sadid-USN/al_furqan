import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/voice_names.dart';
import 'package:al_furqan/core/localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Source extends Fake implements ReaderRepository, VoiceNames {
  final delayed = Completer<Map<int, String>>();
  @override
  Future<Map<int, String>> voiceNames(String language) async {
    if (language == 'ru') return delayed.future;
    if (language == 'tg') throw Failure.offline;
    return {4: 'Sample'};
  }
}

void main() {
  test('partial localized names preserve recording IDs', () {
    expect(
      decodeVoiceNames({
        'recitations': [
          {
            'id': 3,
            'translated_name': {'name': ' Demo '},
          },
          {'id': 1, 'translated_name': null},
          {
            'id': 2,
            'translated_name': {'name': ' '},
          },
          {
            'id': 7,
            'translated_name': {'name': false},
          },
        ],
      }),
      {3: 'Demo'},
    );
  });
  test(
    'old language cannot replace current names and offline restores defaults',
    () async {
      final repo = _Source();
      final bloc = VoiceNamesBloc(repo);
      addTearDown(bloc.close);
      bloc.add(const VoiceLanguage('ru'));
      await bloc.stream.firstWhere((s) => s.code == 'ru');
      bloc.add(const VoiceLanguage('ar'));
      await bloc.stream.firstWhere((s) => s.labels.isNotEmpty);
      repo.delayed.complete({4: 'Other'});
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.labels, {4: 'Sample'});
      bloc.add(const VoiceLanguage('tg'));
      await bloc.stream.firstWhere((s) => s.failure == Failure.offline);
      expect(bloc.state.labels, isEmpty);
    },
  );
  test('every app language covers the catalog, UI keys and placeholders', () {
    Map<String, dynamic> read(String code) =>
        jsonDecode(File('assets/translations/$code.json').readAsStringSync())
            as Map<String, dynamic>;
    final base = read('en');
    expect(
      AppLocales.catalog.values.map((entry) => entry.$1),
      unorderedEquals((base['language'] as Map).keys),
    );
    final codes = AppLocales.supported.map((locale) => locale.languageCode);
    expect(
      codes,
      unorderedEquals(
        Directory('assets/translations')
            .listSync()
            .where((f) => f.path.endsWith('.json'))
            .map((f) => f.uri.pathSegments.last.split('.').first),
      ),
    );
    for (final code in codes) {
      final values = read(code);
      expect(values.keys, unorderedEquals(base.keys), reason: code);
      for (final key in base.keys) {
        if (key == 'language') {
          expect(
            (values[key] as Map).keys,
            unorderedEquals((base[key] as Map).keys),
            reason: code,
          );
          continue;
        }
        final value = values[key] as String;
        if (code != 'ru' && key == 'privacyBody') expect(value, base[key]);
        expect(value.trim(), isNotEmpty, reason: '$code.$key');
        expect(
          '{}'.allMatches(value).length,
          '{}'.allMatches(base[key] as String).length,
          reason: '$code.$key',
        );
      }
    }
  });
  testWidgets('all locales load material controls with correct direction', (
    tester,
  ) async {
    for (final locale in AppLocales.supported) {
      await tester.pumpWidget(
        MaterialApp(
          supportedLocales: AppLocales.supported,
          locale: locale,
          localizationsDelegates: const [
            AppLocales.directional,
            ...GlobalMaterialLocalizations.delegates,
            ...AppLocales.delegates,
          ],
          home: const Scaffold(body: TextField()),
        ),
      );
      await tester.pumpAndSettle();
      final c = tester.element(find.byType(TextField));
      expect(Localizations.localeOf(c), locale);
      expect(
        Directionality.of(c),
        AppLocales.rtl.contains(locale.languageCode)
            ? TextDirection.rtl
            : TextDirection.ltr,
        reason: locale.toString(),
      );
    }
  });
}

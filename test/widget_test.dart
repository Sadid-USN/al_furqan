import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;

import 'dart:ui' as ui;

import 'package:al_furqan/common/al_frurqan_loader.dart';

import 'package:al_furqan/Feature/presentation/reader/verse_card.dart';
import 'package:al_furqan/Feature/presentation/reader/library_shelf.dart';
import 'package:al_furqan/Feature/presentation/reader/reciter_tile.dart';
import 'package:al_furqan/Feature/presentation/reader/voice_waveform.dart';
import 'package:al_furqan/Feature/presentation/reader/search_caret.dart';
import 'package:al_furqan/Feature/data/reader/system_dictation.dart';

import 'package:flutter/services.dart'
    show rootBundle, MethodCall, MethodChannel;

import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/data/reader/tajweed.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/audio_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/controls.dart';
import 'package:al_furqan/Feature/presentation/reader/download_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/paper.dart';
import 'package:al_furqan/Feature/presentation/reader/reader_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/quran_reader_page.dart';
import 'package:al_furqan/Feature/presentation/reader/ornament.dart';
import 'package:al_furqan/core/reader/design.dart';
import 'package:al_furqan/common/assets.dart';
import 'package:al_furqan/Feature/presentation/reader/wood_surface.dart';
import 'package:al_furqan/main.dart';
import 'package:al_furqan/core/localization.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'synthetic.dart';

Leaf leaf(int n) => decodePage(envelope(fixture(n)), n);
const sample = (name: 'Test', id: 'sample', language: 'russian', tafsir: true);

class Memory implements ReaderStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String k) async => values[k];
  @override
  Future<void> write(String k, String v) async {
    values[k] = v;
  }

  @override
  Future<void> close() async {}
}

class FontProbe extends Repository {
  FontProbe(int edition) {
    selectedMushaf = edition;
  }

  @override
  Future<Leaf> page(int n) async =>
      (await super.page(n)).copyWith(mushaf: selectedMushaf);
}

class ShortSpread extends Repository {
  @override
  Future<Leaf> page(int n) async {
    if (n != 2) return super.page(n);
    final data = envelope(fixture(n));
    for (final word in data['words'] as List) {
      word['line_number'] += 2;
    }
    data['lines'] = [
      {'line_number': 1, 'line_type': 'surah_name', 'surah_number': 2},
      {'line_number': 3, 'line_type': 'center'},
    ];
    return decodePage(data, n);
  }
}

class _Parts extends Repository {
  _Parts(this.parts);
  final List<Leaf> parts;
  @override
  Future<Leaf> page(int n) async => parts[n - 1];
}

class ShelfCatalog extends Repository {
  @override
  Future<List<Edition>> editions(bool tafsir) async => [
    for (var i = 0; i < 5; i++)
      (
        name: 'Demo $i · Author $i',
        id: '$i',
        language: 'english',
        tafsir: tafsir,
      ),
  ];
}

class OfflineBooks extends Repository {
  @override
  Future<List<Edition>> downloadedEditions(bool tafsir) async =>
      tafsir ? [sample] : [];
  @override
  Future<List<Edition>> editions(bool tafsir) async => throw Failure.offline;
}

class LocalVerseBooks extends OfflineBooks {
  @override
  Future<List<Edition>> downloadedEditions(bool tafsir) async => tafsir
      ? [sample]
      : [(name: 'Demo', id: 'sample', language: 'english', tafsir: false)];

  @override
  Future<String?> downloadedNote(
    Chapter chapter,
    Verse ref,
    Edition edition,
  ) async => ref.ayah == 3 ? '${edition.name} ${ref.key}' : null;

  @override
  Future<Map<Verse, String>> notes(int chapter, Edition edition) async =>
      throw StateError('Preview must not fetch an edition');
}

class VerseDownloads extends Repository {
  static const translation = (
    name: 'Demo',
    id: '1',
    language: 'english',
    tafsir: false,
  );
  final saved = <Edition>[];
  int catalogCalls = 0;
  int downloads = 0;
  bool fail = false;
  @override
  Future<List<Edition>> editions(bool tafsir) async {
    catalogCalls++;
    return [tafsir ? sample : translation];
  }

  @override
  Future<List<Edition>> downloadedEditions(bool tafsir) async =>
      saved.where((e) => e.tafsir == tafsir).toList();
  @override
  Future<String?> downloadedNote(
    Chapter chapter,
    Verse ref,
    Edition edition,
  ) async => saved.contains(edition) ? '${edition.name} ${ref.key}' : null;
  @override
  Future<Map<Verse, String>> notes(int chapter, Edition edition) async {
    downloads++;
    if (fail) throw Failure.offline;
    saved.add(edition);
    return {
      for (var i = 1; i <= 7; i++)
        (surah: chapter, ayah: i): '${edition.name} $chapter:$i',
    };
  }
}

class LocalizedRepository extends Repository implements VoiceNames {
  @override
  Future<Map<int, String>> voiceNames(String language) async =>
      language == 'ru' ? {2: 'Пример'} : {};
}

class Repository extends Fake implements ReaderRepository {
  @override
  Future<List<VerseHit>> verseCatalog() async => [
    VerseHit(leaf(1).refs.first, 1, 'Demo'),
    VerseHit(leaf(3).refs.last, 3, 'اختِبار تجريبي'),
  ];

  @override
  int selectedMushaf = Mushaf.defaultId;
  @override
  Future<void> selectMushaf(int id, int page) async {
    selectedMushaf = id;
  }

  @override
  Future<int> cacheBytes({bool clear = false}) async => clear ? 0 : 1000000;
  @override
  Future<List<Edition>> downloadedEditions(bool tafsir) async => [];
  @override
  Future<ListeningVerse> listeningVerse(String locale) async =>
      (arabic: 'Sample', translation: 'Demo $locale', edition: 'Test');
  Position last = const Position(informed: true);
  final pending = Completer<Leaf>();
  @override
  Future<Position> restore() async => last;
  @override
  Future<void> save(Position p) async {
    last = p;
  }

  @override
  Future<void> close() async {}
  @override
  void cancelPagesExcept(int n) {}
  @override
  Future<List<Chapter>> chapters() async => decodeChapters(syntheticChapters());
  @override
  Future<List<Edition>> editions(bool tafsir) async => [sample];
  @override
  Future<Leaf> page(int n) async {
    if (n == 4) return pending.future;
    if (![1, 2, 3, 440, 604].contains(n)) throw Failure.offline;
    return leaf(n);
  }

  @override
  Future<Map<Verse, String>> notes(int chapter, Edition edition) async => {
    for (int i = 1; i <= 10; i++)
      (surah: chapter, ayah: i): "Sample $chapter/$i ${'test ' * 80}",
  };
  @override
  Future<List<Voice>> voices(Verse ref) async => [
    (id: 1, name: 'Test', style: 'Murattal'),
    (id: 2, name: 'Test', style: 'Mujawwad'),
    (id: 3, name: 'Demo', style: null),
  ];
  @override
  Future<Recording> recording(Verse ref, Voice voice) async => (
    id: 1,
    ref: ref,
    voice: voice,
    url: Uri.https('example.org'),
    times: const <WordTime>[],
  );
}

class DelayedAudioRepository extends Repository {
  DelayedAudioRepository({this.surah = 2});
  final int surah;
  final release = Completer<void>();
  @override
  Future<Recording> recording(Verse ref, Voice voice) async {
    if (ref.surah == surah) await release.future;
    return super.recording(ref, voice);
  }
}

class PausedDownload extends DemoLibrary {
  final stopped = Completer<void>();
  @override
  Future<void> download(
    Voice voice,
    Chapter chapter,
    void Function(int) progress,
  ) async {
    progress(6);
    await stopped.future;
    throw Failure.cancelled;
  }

  @override
  void cancel() => stopped.complete();
}

class MobileLibrary extends DemoLibrary implements AudioStorage {
  @override
  Future<bool> wifi() async => false;
  @override
  Stream<bool> get wifiChanges => const Stream.empty();
  @override
  Future<AudioSpace> space() async =>
      (free: 5, total: 10, sizes: <AudioKey, int>{});
}

class DemoLibrary implements AudioLibrary {
  final copies = <AudioKey, AudioCopy>{};
  @override
  Future<Map<AudioKey, AudioCopy>> inventory() async => copies;
  @override
  Future<void> download(
    Voice voice,
    Chapter chapter,
    void Function(int) progress,
  ) async {
    copies[(voice: voice.id, surah: chapter.number)] = (
      voice: voice,
      count: chapter.count,
    );
    progress(chapter.count);
  }

  @override
  Future<void> remove(int voice, {int? surah}) async {
    copies.removeWhere(
      (k, v) => k.voice == voice && (surah == null || k.surah == surah),
    );
  }

  @override
  void cancel() {}
  @override
  void close() {}
}

class Player extends Fake implements Recitation {
  @override
  Future<void> speed(double value) async {}
  @override
  Future<void> repeat(bool value) async {}
  final events = StreamController<Playback>.broadcast();
  @override
  Stream<Playback> get status => events.stream;
  @override
  Stream<Duration> get position => const Stream.empty();
  @override
  Duration get duration => const Duration(seconds: 12);
  @override
  Future<void> dispose() => events.close();
  @override
  Future<void> pause() async => events.add(Playback.paused);
  @override
  Future<void> resume() async => events.add(Playback.playing);
  @override
  Future<void> start(
    Recording track, {
    Duration offset = Duration.zero,
    Future<bool> Function()? routeCheck,
  }) => resume();
  @override
  Future<void> seek(Duration value) async {
    seekTo = value;
  }

  Duration? seekTo;
}

// A completed source can report completion again when paused before replacement.
class CompletingPlayer extends Player {
  final started = <Verse>[];
  bool completed = false;

  void finish() {
    completed = true;
    events.add(Playback.ended);
  }

  @override
  Future<void> pause() async {
    if (completed) {
      events.add(Playback.ended);
    } else {
      await super.pause();
    }
  }

  @override
  Future<void> start(
    Recording track, {
    Duration offset = Duration.zero,
    Future<bool> Function()? routeCheck,
  }) async {
    started.add(track.ref);
    completed = false;
    await super.start(track, offset: offset, routeCheck: routeCheck);
  }
}

Future<void> settle() async =>
    Future<void>.delayed(const Duration(milliseconds: 15));

class PreparingReader extends Repository implements ReaderPreparation {
  final stages = StreamController<Preparation?>();
  @override
  Stream<Preparation?> get preparation => stages.stream;
  @override
  Future<Leaf> page(int n) => n == 1 ? pending.future : super.page(n);
}

class RecoveringReader extends Repository implements ReaderUpdates {
  final updates = StreamController<void>();
  @override
  Stream<void> get revisions => updates.stream;
  bool connected = false;
  @override
  Future<Leaf> page(int n) async {
    if (!connected) throw Failure.localUsb;
    return super.page(n);
  }
}

Future<void> openReciterDetails(
  WidgetTester t,
  Repository repo,
  DemoLibrary library,
) async {
  await t.pumpWidget(
    MyApp(repository: repo, createPlayer: Player.new, library: library),
  );
  await t.pumpAndSettle();
  await t.tapAt(const Offset(110, 260));
  await t.pump(const Duration(milliseconds: 450));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Settings'));
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('Reciters'));
  await t.pumpAndSettle();
  await t.tap(find.text('Reciters'));
  await t.pumpAndSettle();
  expect(find.byType(ReciterAvatar), findsWidgets);
  final search = find.byType(TextField);
  expect(
    t.getBottomLeft(find.byIcon(Icons.storage_rounded)).dy,
    lessThan(t.getTopLeft(search).dy),
  );
  expect(
    t.getBottomLeft(search).dy,
    lessThan(t.getTopLeft(find.byType(WoodChoice).first).dy),
  );
  expect(t.widget<SearchCaret>(find.byType(SearchCaret)).enabled, isTrue);
  await t.enterText(search, 'test');
  await t.pumpAndSettle();
  expect(find.text('Demo'), findsNothing);
  await t.enterText(search, '');
  await t.pumpAndSettle();
  expect(find.text('Murattal'), findsWidgets);
  await t.tap(find.widgetWithText(WoodChoice, 'Murattal'));
  await t.pumpAndSettle();
  expect(find.text('Test'), findsOneWidget);
  expect(find.text('Demo'), findsNothing);
  await t.tap(find.byTooltip('Listen to a sample'));
  await t.pumpAndSettle();
  expect(find.byTooltip('Stop sample'), findsOneWidget);
  await t.tap(find.byTooltip('Stop sample'));
  await t.pumpAndSettle();
  await t.tap(find.text('Test'));
  await t.pumpAndSettle();
}

void main() {
  test('Mobile downloads require explicit permission', () async {
    final repo = Repository();
    final library = MobileLibrary();
    final bloc = DownloadBloc(library, repo);
    addTearDown(bloc.close);
    await bloc.stream.firstWhere((s) => s.busy == null);
    final chapters = await repo.chapters();
    const voice = (id: 1, name: 'Test', style: null);
    for (final mobile in [false, true]) {
      final done = bloc.stream.firstWhere((s) => s.busy == null);
      bloc.add(SaveSelection(voice, chapters, mobile: mobile));
      expect((await done).wifiRequired, !mobile);
      expect(library.copies, hasLength(mobile ? chapters.length : 0));
    }
  });
  test('successful sync clears the previous connection error', () async {
    final repo = RecoveringReader();
    final bloc = QuranReaderBloc(ReadPage(repo))..add(OpenReader());
    addTearDown(repo.updates.close);
    addTearDown(bloc.close);
    await bloc.stream.firstWhere((s) => s.errors[1] == Failure.localUsb);
    repo.connected = true;
    repo.updates.add(null);
    final recovered = await bloc.stream.firstWhere((s) => s.current != null);
    expect(recovered.errors.containsKey(1), isFalse);
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    // Cached asset futures belong to the previous widget test's async zone.
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
    EasyLocalization.logger.enableBuildModes = [];
    await EasyLocalization.ensureInitialized();
  });
  testWidgets('first launch uses the preferred supported device language', (
    t,
  ) async {
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    for (final (preferences, expected) in [
      ([const Locale('ru', 'RU')], 'ru'),
      ([const Locale('en', 'US')], 'en'),
      ([const Locale('xx'), const Locale('tg', 'TJ')], 'tg'),
      ([const Locale('xx')], 'en'),
    ]) {
      t.platformDispatcher.localesTestValue = preferences;
      await t.pumpWidget(
        MyApp(repository: Repository(), createPlayer: Player.new),
      );
      await t.pumpAndSettle();
      expect(t.element(find.byType(ReaderBook)).locale, Locale(expected));
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
  test('incomplete tajweed falls back to the entire original page', () {
    final data = envelope(fixture(1));
    final items = data['words'] as List<Json>;
    for (final item in items.where(
      (item) => item['char_type_name'] == 'word',
    )) {
      item['text_uthmani_tajweed'] = 'X<rule class=ikhafa>Y</rule>';
    }
    final complete = decodePage(data, 1);
    expect(
      complete.tajweed[complete.words.first]!.last.rule,
      TajweedRule.ikhfa,
    );
    expect(complete.tajweed.containsKey(complete.words.last), isFalse);
    items[2].remove('text_uthmani_tajweed');
    final fallback = decodePage(data, 1);
    expect(fallback.tajweed, isEmpty);
    expect(fallback.words, complete.words);
  });
  test('tajweed keeps nested marks and rejects incomplete rules', () {
    final runs = parseTajweed(
      'A<rule class=madda_normal>B<rule class=custom-alef-maksora>C</rule>D</rule>E',
    )!;
    expect(runs.map((r) => r.text).join(), 'ABCDE');
    expect(runs.map((r) => r.rule), [
      null,
      ...List.filled(3, TajweedRule.normal),
      null,
    ]);
    for (final bad in [
      null,
      '',
      '<rule class=slnt>A',
      'A</rule>',
      '<rule class=new>A</rule>',
    ]) {
      expect(parseTajweed(bad), isNull);
    }
    final saved = const SavedReader(
      1,
      false,
      false,
      true,
      {},
      null,
      null,
      tajweed: true,
    ).toJson();
    expect(SavedReader.fromJson(saved).position.tajweed, isTrue);
    saved.remove('tajweed');
    expect(SavedReader.fromJson(saved).position.tajweed, isFalse);
  });
  testWidgets('tajweed starts off and can be turned on and back off', (
    t,
  ) async {
    final repo = Repository()..last = const Position(informed: true);
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(300, 260));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    final toggle = find.byType(WoodSwitchTile);
    await t.ensureVisible(toggle);
    await t.pumpAndSettle();
    expect(t.widget<WoodSwitchTile>(toggle).value, isFalse);
    expect(
      t.getCenter(find.text('قٓ')).dx,
      lessThan(t.getCenter(find.text('Show Tajweed colors')).dx),
    );
    for (final enabled in [true, false]) {
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(t.widget<WoodSwitchTile>(toggle).value, enabled);
      expect(repo.last.tajweed, enabled);
    }
  });
  test('quarter follows the first verse and resets at the next hizb', () {
    final base = leaf(1);
    expect(base.quarter, isNull);
    for (var i = 1; i <= 4; i++) {
      expect(base.copyWith(rubElHizb: [i, i + 1]).quarter, i);
    }
    expect(base.copyWith(hizb: [2], rubElHizb: [5]).quarter, 1);
    expect(base.copyWith(hizb: [1], rubElHizb: [5]).quarter, isNull);
  });
  testWidgets('page heading keeps hizb at the right margin', (t) async {
    final repo = Repository()..last = const Position(informed: true, page: 1);
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    await t.pumpAndSettle();
    final heading = find.byType(PageHeading).first;
    final hizb = find.descendant(of: heading, matching: find.text('Hizb 1'));
    expect(
      t.getTopRight(hizb).dx,
      closeTo(t.getTopRight(heading).dx - R.xs, 0.1),
    );
  });
  test('share joins contiguous words and excludes the end marker', () async {
    final reader = ReadPage(Repository());
    final page = leaf(1);
    final ref = page.refs.first;
    expect(await reader.completeVerse(page, ref), 'TEST1 TEST2 TEST3');
    final continuation = Leaf(2, page.words.skip(2).take(2).toList());
    final previous = Leaf(1, page.words.take(2).toList());
    final parts = ReadPage(_Parts([previous, continuation]));
    for (final part in [previous, continuation]) {
      expect(await parts.completeVerse(part, ref), 'TEST1 TEST2 TEST3');
    }
    final gap = Leaf(2, page.words.skip(3).take(1).toList());
    await expectLater(parts.completeVerse(gap, ref), throwsA(Failure.invalid));
    await expectLater(
      parts.completeVerse(continuation.copyWith(mushaf: Mushaf.kfgqpc), ref),
      throwsA(Failure.invalid),
    );
  });
  testWidgets('share a saved translation, combined or Arabic only', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MyApp(repository: LocalVerseBooks(), createPlayer: Player.new),
    );
    await t.pumpAndSettle();
    await t.longPress(find.text('TEST2').at(2));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Share verse'));
    await t.pumpAndSettle();
    VerseCard preview() => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((v) => v.painter)
        .whereType<VerseCard>()
        .single;
    final original = preview().text;
    expect(CardTone.values.length, 6);
    expect(CardTone.values.map((tone) => tone.page).toSet(), hasLength(6));
    expect(preview().tone, CardTone.ivory);
    expect(original, isNotEmpty);
    expect(preview().translation, isNull);
    await t.tap(find.text('Translation').last);
    await t.pumpAndSettle();
    expect(preview().text, isEmpty);
    expect(preview().translation, 'Demo 1:3');
    expect(preview().author, 'Demo');
    await t.tap(find.byTooltip('Arabic + Translation'));
    await t.pumpAndSettle();
    expect(preview().text, original);
    expect(preview().translation, 'Demo 1:3');
    for (final tone in CardTone.values) {
      await t.tap(find.byTooltip('${LocaleKeys.theme.tr()} ${tone.index + 1}'));
      await t.pumpAndSettle();
      expect(preview().tone, tone);
    }
    expect(t.takeException(), isNull);
  });

  test(
    'card links match the app on each platform and long text is preserved',
    () {
      expect(
        VerseStoreLinks.forPlatform(TargetPlatform.iOS),
        endsWith('/id6852504313'),
      );
      expect(
        VerseStoreLinks.forPlatform(TargetPlatform.android),
        endsWith('id=app.alfurqan.reader'),
      );
      final card = VerseCard(
        text: 'TEST ' * 140,
        translation: 'Example ' * 130,
        author: 'Demo',
        caption: '1:3',
        credit: 'Test',
        mushaf: Mushaf.id,
        tone: CardTone.sage,
      );
      expect(card.fitsBoth, isFalse);
    },
  );

  testWidgets('card exports distinct PNGs and grows for long verses', (
    t,
  ) async {
    await t.runAsync(() async {
      final images = <List<int>>[];
      for (final (dark, long) in [
        (false, false),
        (true, false),
        (true, true),
      ]) {
        final png = await VerseCard(
          text: long ? 'TEST ' * 140 : 'TEST',
          caption: 'Test 1:1',
          credit: 'Test',
          mushaf: Mushaf.id,
          tone: dark ? CardTone.dusk : CardTone.sage,
        ).png();
        final info = await ui.ImmutableBuffer.fromUint8List(png);
        final image = await ui.ImageDescriptor.encoded(info);
        expect(image.width, 1200);
        expect(image.height, long ? greaterThan(1500) : equals(1500));
        image.dispose();
        info.dispose();
        images.add(png);
      }
      expect(images.first, isNot(equals(images[1])));
    });
  });
  testWidgets('single surah starts immediately and cancels inside the row', (
    t,
  ) async {
    final repo = Repository();
    final library = PausedDownload();
    await openReciterDetails(t, repo, library);
    await t.tap(find.byTooltip('Download this surah').first);
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    final bar = find.byType(LinearProgressIndicator).last;
    expect(
      t.widget<LinearProgressIndicator>(bar).value,
      6 / (await repo.chapters()).first.count,
    );
    final stop = find.byTooltip('Cancel download');
    expect(
      find.descendant(of: stop, matching: find.byIcon(Icons.close_rounded)),
      findsOneWidget,
    );
    await t.tap(stop);
    await t.pumpAndSettle();
    expect(library.stopped.isCompleted, isTrue);
    expect(library.copies, isEmpty);
    expect(find.byTooltip('Download this surah'), findsWidgets);
  });
  testWidgets('reciters preview, style filter, download all and remove', (
    t,
  ) async {
    final repo = Repository();
    final library = DemoLibrary();
    await library.download(
      (id: 1, name: 'Solo', style: null),
      (await repo.chapters()).first,
      (_) {},
    );
    await openReciterDetails(t, repo, library);
    expect(
      find.widgetWithText(WoodControl, 'Download all · 113'),
      findsOneWidget,
    );
    expect(t.widget<SearchCaret>(find.byType(SearchCaret)).enabled, isTrue);
    await t.tap(find.text('Download all · 113'));
    await t.pumpAndSettle();
    expect(find.text('Download surahs · 113'), findsOneWidget);
    expect(find.widgetWithText(WoodControl, 'Download'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(library.copies.length, 1);
    await t.tap(find.text('Download all · 113'));
    await t.pumpAndSettle();
    await t.tap(find.text('Download'));
    await t.pumpAndSettle();
    expect(library.copies.length, 114);
    await t.tap(find.byTooltip('Delete this surah from this device?').first);
    await t.pumpAndSettle();
    expect(find.widgetWithText(WoodControl, 'Delete'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(library.copies, hasLength(114));
    await t.tap(find.byTooltip('Delete this surah from this device?').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(library.copies.length, 113);
    await t.tap(find.byTooltip('Download this surah').first);
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(find.byIcon(Icons.remove_rounded), findsWidgets);
    expect(library.copies.length, 114);
    await t.tap(find.byTooltip('Delete all by this reciter'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(WoodControl, 'Delete'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(library.copies, hasLength(114));
    await t.tap(find.byTooltip('Delete all by this reciter'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(library.copies, isEmpty);
  });
  testWidgets(
    'download ring replaces the button without moving playback and cancels on tap',
    (t) async {
      final repo = Repository()
        ..last = const Position(
          informed: true,
          voice: (id: 1, name: 'Demo', style: null),
        );
      final library = PausedDownload();
      await t.pumpWidget(
        MyApp(repository: repo, createPlayer: Player.new, library: library),
      );
      await t.pumpAndSettle();
      await t.tapAt(const Offset(110, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Play'));
      await t.pumpAndSettle();
      final save = find.byTooltip('Download this surah');
      final center = t.getCenter(save);
      final pause = t.getCenter(find.byTooltip('Pause'));
      expect(find.byType(Slider), findsNothing);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(t.getCenter(find.text('6/15')), center);
      expect(
        t.getSize(find.byTooltip('Cancel download')),
        const Size.square(48),
      );
      expect(
        t.getSize(
          find
              .ancestor(
                of: find.text('6/15'),
                matching: find.byType(CustomPaint),
              )
              .first,
        ),
        const Size.square(32),
      );
      expect(t.getCenter(find.byTooltip('Pause')), pause);
      await t.tap(find.byTooltip('Cancel download'));
      await t.pumpAndSettle();
      expect(library.stopped.isCompleted, isTrue);
      expect(save, findsOneWidget);
    },
  );
  testWidgets(
    'download current surah, confirm deletion in settings and keep the other reciter',
    (t) async {
      t.view.physicalSize = const Size(430, 970);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        t.view.resetDevicePixelRatio();
        t.view.resetPhysicalSize();
      });
      final repo = Repository()
        ..last = const Position(
          informed: true,
          voice: (id: 1, name: 'A', style: null),
        );
      final library = DemoLibrary();
      await library.download(
        (id: 2, name: 'B', style: null),
        (await repo.chapters()).first,
        (_) {},
      );
      await t.pumpWidget(
        MyApp(repository: repo, createPlayer: Player.new, library: library),
      );
      await t.pumpAndSettle();
      await t.tapAt(const Offset(110, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.headphones_rounded));
      await t.pumpAndSettle();
      expect(find.text('Test'), findsNWidgets(2));
      await t.tap(find.text('Test').first);
      await t.pumpAndSettle();
      expect(repo.last.voice?.id, 1);
      expect(find.text('Test'), findsNothing);
      expect(find.byTooltip('Pause'), findsOneWidget);
      await t.tap(find.byTooltip('Download this surah'));
      await t.pumpAndSettle();
      expect(library.copies[(voice: 1, surah: 1)]?.count, 15);
      await t.tap(find.byTooltip('Settings'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Reciters'));
      await t.pumpAndSettle();
      await t.tap(find.text('Reciters'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(WoodChoice, 'Murattal'));
      await t.pumpAndSettle();
      await t.tap(find.text('Test'));
      await t.pumpAndSettle();
      final remove = find
          .byTooltip('Delete this surah from this device?')
          .first;
      await t.ensureVisible(remove);
      await t.tap(remove);
      await t.pumpAndSettle();
      expect(library.copies, hasLength(2));
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(library.copies.keys.single.voice, 2);
    },
  );
  testWidgets('light first launch shows real download and save progress', (
    t,
  ) async {
    final repo = PreparingReader();
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(const Position().dark, isFalse);
    expect(find.byType(WoodLoader), findsOneWidget);
    expect(find.byType(AlFrurqanLoader), findsNothing);
    expect(
      Theme.of(t.element(find.byType(Scaffold).first)).brightness,
      Brightness.light,
    );
    repo.stages.add((
      step: PreparationStep.downloadText,
      bytes: 2500000,
      fraction: null,
    ));
    await t.pump();
    await t.pump();
    expect(find.text('Step 1 of 6 · 2.5 MB received'), findsOneWidget);
    final logo = find.byType(AlFrurqanLoader);
    final segments = find.byType(LinearProgressIndicator);
    expect(find.byType(WoodLoader), findsNothing);
    expect(logo, findsOneWidget);
    expect(segments, findsNWidgets(PreparationStep.values.length));
    expect(t.getBottomLeft(logo).dy, lessThan(t.getTopLeft(segments.first).dy));
    repo.stages.add((
      step: PreparationStep.saveLayout,
      bytes: 0,
      fraction: 0.5,
    ));
    await t.pump();
    await t.pump();
    expect(find.text('Step 6 of 6 · 50%'), findsOneWidget);
    expect(logo, findsOneWidget);
    expect(t.widget<LinearProgressIndicator>(segments.last).value, 0.5);
    repo.pending.complete(leaf(1));
    await t.pumpAndSettle();
    expect(logo, findsNothing);
    expect(find.byType(WoodLoader), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await repo.stages.close();
  });

  testWidgets(
    'reader toolbar and page jump preserve navigation and reject invalid pages',
    (t) async {
      final repo = Repository()..last = const Position(informed: true, page: 2);
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(300, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      expect(find.byTooltip('Bookmark'), findsNothing);
      expect(find.text('Quran Foundation'), findsNothing);
      expect(
        t.getCenter(find.byTooltip('Settings')).dx,
        greaterThan(t.getCenter(find.byTooltip('Surahs')).dx),
      );
      expect(
        t.getCenter(find.byTooltip('Play')).dx,
        lessThan(t.getCenter(find.byTooltip('Choose a reciter')).dx),
      );
      final theme = t.getCenter(find.byTooltip('Switch theme'));
      for (final label in ['Next page', 'Page 2', 'Previous page']) {
        final point = t.getCenter(find.byTooltip(label));
        expect(point.dy, theme.dy);
        expect(point.dx, greaterThan(theme.dx));
      }
      await t.tap(find.text('Page 2'));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '2');
      await t.enterText(find.byType(TextField), '605');
      await t.tap(find.text('Go'));
      await t.pumpAndSettle();
      expect(find.byType(JumpDialog), findsOneWidget);
      expect(find.widgetWithText(WoodAction, 'Go'), findsOneWidget);
      expect(repo.last.page, 2);
      await t.enterText(find.byType(TextField), '604');
      await t.tap(find.text('Go'));
      await t.pumpAndSettle();
      expect(find.byType(JumpDialog), findsNothing);
      expect(repo.last.page, 604);
    },
  );

  testWidgets(
    'English by default, switch to Russian and persist without losing position',
    (t) async {
      PackageInfo.setMockInitialValues(
        appName: 'Test',
        packageName: 'test',
        version: '1.2.3',
        buildNumber: '45',
        buildSignature: '',
      );
      final repo = Repository()..last = const Position(informed: true, page: 2);
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      expect(find.text('Demo 2'), findsOneWidget);
      await t.tapAt(const Offset(300, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Settings'));
      await t.pumpAndSettle();
      expect(find.text('App language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      final preferred = find.text('KFGQPC Hafs');
      final other = find.text('Uthmani Hafs');
      expect(t.getCenter(preferred).dy, lessThan(t.getCenter(other).dy));
      expect(
        t
            .widget<ListTile>(find.widgetWithText(ListTile, 'KFGQPC Hafs'))
            .selected,
        isTrue,
      );
      await t.tap(other);
      await t.pumpAndSettle();
      expect(repo.selectedMushaf, Mushaf.id);
      expect(t.getCenter(preferred).dy, lessThan(t.getCenter(other).dy));
      await t.tap(preferred);
      await t.pumpAndSettle();
      expect(repo.selectedMushaf, Mushaf.kfgqpc);
      await t.drag(find.byType(ListView).last, const Offset(0, -410));
      await t.pumpAndSettle();
      await t.tap(find.text('Clear cache'));
      await t.pumpAndSettle();
      expect(find.text('Cache cleared'), findsOneWidget);
      final about = find.text('About the app');
      final cache = find.text('Temporary cache');
      expect(
        t.getCenter(find.text('Reciters')).dy,
        lessThan(t.getCenter(cache).dy),
      );
      expect(t.getCenter(cache).dy, lessThan(t.getCenter(about).dy));
      expect(find.textContaining('Quran Foundation API'), findsNothing);
      final version = find.text('Version 1.2.3 (45)');
      await t.ensureVisible(version);
      await t.pumpAndSettle();
      expect(t.getTopLeft(version).dy, greaterThan(t.getBottomLeft(about).dy));
      await t.ensureVisible(about);
      await t.pumpAndSettle();
      await t.tap(about);
      await t.pumpAndSettle();
      expect(version, findsNothing);
      expect(find.text('Al-Furqan'), findsOneWidget);
      expect(
        find.textContaining('You can read downloaded editions'),
        findsOneWidget,
      );
      expect(find.textContaining('Quran Foundation API'), findsOneWidget);
      expect(
        find.widgetWithText(WoodControl, 'Privacy Policy'),
        findsOneWidget,
      );
      expect(find.widgetWithText(WoodControl, 'Support'), findsOneWidget);
      final privacy = find.text('Read privacy policy offline');
      await t.ensureVisible(privacy);
      await t.pumpAndSettle();
      await t.tap(privacy);
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);
      await t.tap(find.text('Close'));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Cache cleared'), findsOneWidget);
      await t.drag(find.byType(ListView).last, const Offset(0, 300));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('English'));
      await t.pumpAndSettle();
      await t.tap(find.text('English'));
      await t.pumpAndSettle();
      expect(find.widgetWithText(WoodOption, 'Русский'), findsOneWidget);
      await t.tap(find.text('Русский').last);
      await t.pumpAndSettle();
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.byTooltip('Настройки'), findsOneWidget);
      expect(repo.last.page, 2);
      await t.pumpWidget(const SizedBox.shrink());
      await EasyLocalization.ensureInitialized();
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      expect(find.text('Demo 2'), findsOneWidget);
      expect(t.element(find.byType(ReaderBook)).locale, AppLocales.russian);
    },
  );
  testWidgets(
    'settings keep wood theme across language, reciter and chapter searches',
    (t) async {
      final repo = Repository()..last = const Position(informed: true, page: 2);
      await t.pumpWidget(
        MyApp(
          repository: repo,
          createPlayer: Player.new,
          library: DemoLibrary(),
        ),
      );
      await t.pumpAndSettle();
      await t.tapAt(const Offset(300, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Settings'));
      await t.pumpAndSettle();
      expect(find.byType(WoodAppBar), findsOneWidget);
      await t.tap(find.text('Switch theme'));
      await t.pumpAndSettle();
      expect(repo.last.dark, isTrue);
      expect(repo.last.page, 2);
      Future<void> checkSearch(String query, String result) async {
        final field = find.byType(TextField);
        final c = t.element(field);
        expect(c.colors.brightness, Brightness.dark);
        expect(c.colors.primary, c.colors.woodKey);
        expect(Theme.of(c).scaffoldBackgroundColor, c.colors.woodSheet);
        await t.enterText(field, query);
        await t.pumpAndSettle();
        expect(find.text(result), findsWidgets);
        await t.tap(find.byTooltip('Clear search'));
        await t.pumpAndSettle();
        expect(t.widget<TextField>(field).controller!.text, isEmpty);
      }

      await t.ensureVisible(find.text('English'));
      await t.tap(find.text('English'));
      await t.pumpAndSettle();
      await checkSearch('рус', 'Русский');
      await t.pageBack();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Reciters'));
      await t.tap(find.text('Reciters'));
      await t.pumpAndSettle();
      await checkSearch('demo', 'Demo');
      await t.tap(find.text('Demo'));
      await t.pumpAndSettle();
      await checkSearch('114', 'Demo 114');
    },
  );

  testWidgets('search by native name, switch to RTL and preserve page order', (
    t,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Test',
      packageName: 'test',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    final repo = Repository()..last = const Position(informed: true, page: 2);
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(300, 260));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'العربية');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ListTile, 'العربية'));
    await t.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(repo.last.page, 2);
    await t.drag(find.byType(PageView), const Offset(650, 0));
    await t.pumpAndSettle();
    expect(repo.last.page, 3);
  });
  test('voice metadata preserves recording IDs and nullable styles', () {
    final voices = decodeVoices({
      'recitations': [
        {'id': 1, 'reciter_name': 'Test', 'style': 'Muallim'},
        {'id': 2, 'reciter_name': 'Test', 'style': null},
        {'id': 3, 'reciter_name': 'Test'},
      ],
    });
    expect(voices.map((v) => v.style), ['Muallim', null, null]);
    expect(voices.map((v) => v.id), [1, 2, 3]);
    final saved = SavedReader(
      1,
      false,
      false,
      true,
      {},
      null,
      voices.first,
    ).toJson();
    expect(SavedReader.fromJson(saved).voice, voices.first);
    (saved['voice'] as Map).remove('style');
    expect(SavedReader.fromJson(saved).voice?.id, 1);
    expect(SavedReader.fromJson(saved).voice?.style, isNull);
  });
  testWidgets('reciter search accepts localized and original names', (t) async {
    final repo = LocalizedRepository();
    await t.pumpWidget(
      MyApp(
        startLocale: AppLocales.russian,
        repository: repo,
        createPlayer: Player.new,
      ),
    );
    await t.pumpAndSettle();
    unawaited(showChoices(t.element(find.byType(ReaderBook)), Menu.voice));
    await t.pumpAndSettle();
    expect(find.text('Demo'), findsOneWidget);
    for (final query in ['test мудж', 'пример']) {
      await t.enterText(find.byType(TextField), query);
      await t.pumpAndSettle();
      expect(find.text('Пример'), findsOneWidget);
      expect(find.byType(ReciterAvatar), findsOneWidget);
      expect(find.text('Demo'), findsNothing);
    }
    await t.tap(find.text('Пример'));
    await t.pumpAndSettle();
    expect(repo.last.voice?.id, 2);
    expect(repo.last.voice?.name, 'Test');
  });
  testWidgets('voice search distinguishes two styles with the same name', (
    t,
  ) async {
    final repo = Repository();
    await t.pumpWidget(
      MyApp(
        startLocale: AppLocales.russian,
        repository: repo,
        createPlayer: Player.new,
      ),
    );
    await t.pumpAndSettle();
    unawaited(showChoices(t.element(find.byType(ReaderBook)), Menu.voice));
    await t.pumpAndSettle();
    expect(find.text('Test'), findsNWidgets(2));
    expect(find.text('Стиль не указан'), findsNothing);
    expect(find.text('Demo'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'murattal');
    await t.pumpAndSettle();
    expect(find.text('Муратталь'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'test мудж');
    await t.pumpAndSettle();
    expect(find.text('Test'), findsOneWidget);
    await t.tap(find.text('Муджаввад'));
    await t.pumpAndSettle();
    expect(repo.last.voice?.id, 2);
    expect(repo.last.voice?.style, 'Mujawwad');
  });
  test('synthetic layouts preserve all lines, end markers, order and surah boundaries', () {
    expect(leaf(1).refs.length, 7);
    expect(leaf(2).refs.first.key, '2:1');
    expect(leaf(3).words.last.line, 15);
    expect(leaf(604).refs.map((r) => r.surah).toSet(), {112, 113, 114});
    expect(() => envelope(fixture(605)), throwsA(Failure.invalid));
  });
  test('reject warning, missing field, wrong page or missing word', () {
    expect(
      () => envelope({
        ...fixture(1),
        'warnings': ['ignored'],
      }),
      throwsA(Failure.unavailable),
    );
    final data = envelope(fixture(1));
    expect(() => decodePage(data, 2), throwsA(Failure.invalid));
    (data['words'] as List).removeAt(1);
    expect(() => decodePage(data, 1), throwsA(Failure.invalid));
    expect(() => decodePage({}, 1), throwsA(Failure.invalid));
  });
  test('never substitute a different translation or voice', () {
    const chapter = (
      number: 1,
      name: 'test',
      english: 'test',
      transliteration: 'test',
      place: null,
      bismillahPre: false,
      meaning: 'test',
      count: 1,
      start: 1,
      last: 1,
    );
    expect(
      () => decodeNotes(
        {'group': 'translations', 'id': 2, 'rows': []},
        chapter,
        (id: 'test', name: 'Test', language: '', tafsir: false),
      ),
      throwsA(Failure.unavailable),
    );
    expect(
      () => decodeRecording(
        {'verse_key': '1:1', 'reciters': []},
        leaf(1).refs.first,
        (id: 1, name: 'test', style: null),
      ),
      throwsA(Failure.unavailable),
    );
  });
  test(
    'persist side, bookmarks and resource without content in preferences',
    () async {
      final db = Memory();
      const p = Position(page: 604, back: true, marks: {1, 2}, edition: sample);
      await db.save(p);
      expect(await db.restore(), p);
    },
  );
  test('old response does not replace page, bounds and flip lock', () async {
    final repo = Repository();
    final b = QuranReaderBloc(ReadPage(repo))..add(OpenReader());
    await settle();
    b
      ..add(Turn(4))
      ..add(Turn(604))
      ..add(Turn(605));
    await settle();
    repo.pending.complete(Leaf(4, leaf(3).words));
    await settle();
    expect(b.state.current?.number, 604);
    expect(b.state.pages.containsKey(4), false);
    b
      ..add(Flip())
      ..add(Flip());
    await settle();
    expect(b.state.position.back, true);
    await b.close();
  });
  test(
    'audio follows file, pause, seek, resume, end advances by one verse',
    () async {
      final player = Player();
      final bloc = QuranAudioBloc(Repository(), player);
      final refs = leaf(1).refs;
      bloc.add(Listen(refs, (name: 'test', id: 1, style: null), 0));
      await settle();
      expect(bloc.state.active, refs.first);
      bloc
        ..add(PauseResume())
        ..add(Seek(const Duration(seconds: 2)));
      await settle();
      expect(bloc.state.status, Playback.paused);
      expect(player.seekTo?.inSeconds, 2);
      bloc.add(PauseResume());
      await settle();
      expect(bloc.state.status, Playback.playing);
      player.events.add(Playback.ended);
      await settle();
      expect(bloc.state.active, refs[1]);
      await bloc.close();
    },
  );
  test('completion during source replacement never skips a verse', () async {
    final player = CompletingPlayer();
    final bloc = QuranAudioBloc(Repository(), player);
    addTearDown(bloc.close);
    final refs = leaf(1).refs.take(5).toList();
    bloc.add(Listen(refs, (name: 'test', id: 1, style: null), 0));
    for (final ref in refs) {
      await settle();
      expect(bloc.state.active, ref);
      player.finish();
      player.events.add(Playback.ended);
    }
    await settle();
    expect(player.started, refs);
    expect(bloc.state.status, Playback.ended);
    expect(bloc.state.active, isNull);
  });
  for (final dark in [false, true]) {
    testWidgets('wood search and audio loading, dark=$dark', (t) async {
      final repo = DelayedAudioRepository(surah: 1)
        ..last = Position(
          informed: true,
          dark: dark,
          voice: (id: 1, name: 'Test', style: null),
        );
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      final book = t.element(find.byType(ReaderBook));
      final paper = book.paper.page;
      for (final menu in [Menu.translation, Menu.tafsir]) {
        unawaited(showChoices(book, menu));
        await t.pumpAndSettle();
        final search = t.element(find.byType(TextField));
        expect(search.colors.primary, book.colors.woodKey);
        expect(search.paper.page, book.colors.woodSheet);
        expect(book.paper.page, paper);
        await t.enterText(find.byType(TextField), 'tes');
        await t.pumpAndSettle();
        expect(find.text('Test'), findsOneWidget);
        await t.tap(find.byTooltip('Close'));
        await t.pumpAndSettle();
      }
      await t.tapAt(const Offset(100, 200));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      await t.pump();
      final loader = find.byType(WoodLoader);
      expect(t.getSize(loader), const Size.square(R.audioButton));
      final ring = find.descendant(
        of: loader,
        matching: find.byType(RotationTransition),
      );
      final turns = t.widget<RotationTransition>(ring).turns;
      await t.pump(R.woodTurn ~/ 4);
      expect(turns.value, greaterThan(0));
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pump();
      final stopped = turns.value;
      await t.pump(R.woodTurn ~/ 4);
      expect(turns.value, stopped);
      repo.release.complete();
      await t.pumpAndSettle();
      expect(loader, findsNothing);
    });
  }
  testWidgets('player keeps the verse badge and transport controls in sync', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    });
    final player = CompletingPlayer();
    final repo = DelayedAudioRepository(surah: 1)
      ..last = const Position(
        informed: true,
        voice: (id: 1, name: 'Test', style: null),
      );
    await t.pumpWidget(MyApp(repository: repo, createPlayer: () => player));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(100, 200));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    Future<void> press(String label) async {
      await t.tap(find.byTooltip(label));
      await t.pumpAndSettle();
    }

    final anchor = t.getCenter(find.byTooltip('Play'));
    expect(
      t.getSize(find.byType(WoodPlayDisc)),
      const Size.square(R.audioButton),
    );
    final size = t.getSize(find.byType(AudioControls));
    final card = t.getRect(
      find.ancestor(
        of: find.byType(AudioControls),
        matching: find.byType(Panel),
      ),
    );
    final controls = t.getRect(find.byType(AudioControls));
    expect(controls.top - card.top, R.s);
    expect(card.bottom - controls.bottom, R.s);
    expect(size.height, 2 * R.touch);
    expect(find.text('Test'), findsNothing);
    expect(find.byTooltip('Choose a reciter'), findsOneWidget);
    await t.tap(find.byTooltip('Play'));
    await t.pump();
    await t.pump();
    expect(t.getCenter(find.byType(WoodLoader)), anchor);
    repo.release.complete();
    await t.pumpAndSettle();
    expect(anchor.dx, t.getCenter(find.byType(AudioControls)).dx);
    expect(
      t.getSize(find.byType(AudioControls)).height,
      lessThanOrEqualTo(2 * R.touch),
    );
    expect(t.getCenter(find.byTooltip('Pause')), anchor);
    expect(
      anchor.dx,
      greaterThan(t.getCenter(find.byTooltip('Previous verse')).dx),
    );
    expect(find.text('1:1'), findsOneWidget);
    expect(find.text('0:12'), findsNothing);
    expect(find.byType(Slider), findsNothing);
    expect(find.byType(Panel), findsNWidgets(2));
    await press('Switch theme');
    expect(
      Theme.of(t.element(find.byType(AudioControls))).brightness,
      Brightness.dark,
    );
    expect(t.getCenter(find.byTooltip('Pause')), anchor);
    final previous = t.getCenter(find.byTooltip('Previous verse'));
    final next = t.getCenter(find.byTooltip('Next verse'));
    expect(previous.dy, anchor.dy);
    expect(next.dy, anchor.dy);
    expect((previous.dx + next.dx) / 2, closeTo(anchor.dx, 0.01));
    expect(t.getCenter(find.byTooltip('Playback speed')).dy, anchor.dy);
    expect(t.getCenter(find.byTooltip('Repeat verse')).dy, anchor.dy);
    for (final speed in ['1.25×', '1.5×', '0.75×', '1.0×']) {
      await press('Playback speed');
      expect(find.text(speed), findsOneWidget);
    }
    await press('Repeat verse');
    expect(find.byIcon(Icons.repeat_one_on_rounded), findsOneWidget);
    await press('Repeat verse');
    expect(find.byIcon(Icons.repeat_one_rounded), findsOneWidget);
    expect(find.byType(Slider), findsNothing);
    await press('Pause');
    expect(t.getCenter(find.byTooltip('Resume')), anchor);
    await press('Resume');
    expect(t.getCenter(find.byTooltip('Pause')), anchor);
    expect(find.byTooltip("Pause"), findsOneWidget);
    player.finish();
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text('1:2'), findsOneWidget);
    await press('Next verse');
    expect(find.text('1:3'), findsOneWidget);
    await press('Previous verse');
    expect(find.text('1:2'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });
  test('page changes discard stale audio and wait for missing pages', () async {
    final repo = DelayedAudioRepository();
    final player = CompletingPlayer();
    final audio = QuranAudioBloc(repo, player);
    addTearDown(audio.close);
    final first = leaf(1).refs, last = leaf(604).refs;
    const voice = (id: 1, name: 'Test', style: null);
    audio.add(Listen(first, voice, 2));
    await settle();
    audio.add(AudioPageChanged(null));
    await settle();
    expect(audio.state.active, isNull);
    expect(audio.state.status, Playback.loading);
    audio.add(AudioPageChanged(leaf(2).refs));
    await settle();
    audio.add(AudioPageChanged(last));
    await settle();
    expect(audio.state.active, last.first);
    expect(audio.state.recording?.voice, voice);
    repo.release.complete();
    await settle();
    expect(player.started, [first[2], last.first]);
    expect(audio.state.queue, last);
    audio.add(AudioPageChanged(null, error: Failure.offline));
    await settle();
    expect(audio.state.active, isNull);
    expect(audio.state.error, Failure.offline);
  });
  testWidgets(
    'RTL swipes follow playback, leave paused audio silent and respect flips',
    (t) async {
      final player = CompletingPlayer();
      final repo = Repository()
        ..last = const Position(
          informed: true,
          voice: (id: 1, name: 'Test', style: null),
        );
      await t.pumpWidget(MyApp(repository: repo, createPlayer: () => player));
      await t.pumpAndSettle();
      const point = Offset(300, 240);
      Future<void> controls() async {
        await t.tapAt(point);
        await t.pump(const Duration(milliseconds: 450));
        await t.pumpAndSettle();
      }

      await controls();
      await t.tap(find.byTooltip('Play'));
      await t.pumpAndSettle();
      await t.dragFrom(const Offset(150, 200), const Offset(550, 0));
      await t.pumpAndSettle();
      expect(player.started, [leaf(1).refs.first, leaf(2).refs.first]);
      await t.tapAt(point);
      await t.pump(const Duration(milliseconds: 70));
      await t.tapAt(point);
      await t.pumpAndSettle();
      expect(repo.last.back, isTrue);
      expect(player.started, hasLength(2));
      await controls();
      await t.tap(find.byTooltip('Pause'));
      await t.pumpAndSettle();
      await t.dragFrom(const Offset(650, 220), const Offset(-550, 0));
      await t.pumpAndSettle();
      expect(repo.last.page, 1);
      expect(player.started, hasLength(2));
      if (find.byType(ReaderControls).evaluate().isEmpty) await controls();
      await t.tap(find.byTooltip('Play'));
      await t.pumpAndSettle();
      expect(player.started.last, leaf(1).refs.first);
      await t.pump(const Duration(seconds: 4));
    },
  );
  for (final russian in [false, true]) {
    testWidgets(
      'three interruptions warn, next turn is blocked until end or timeout ($russian)',
      (t) async {
        final player = CompletingPlayer();
        final repo = Repository()
          ..last = Position(
            informed: true,
            dark: russian,
            voice: const (id: 1, name: 'Test', style: null),
          );
        await t.pumpWidget(
          MyApp(
            repository: repo,
            createPlayer: () => player,
            startLocale: russian ? AppLocales.russian : AppLocales.english,
          ),
        );
        await t.pumpAndSettle();
        await t.tapAt(const Offset(300, 200));
        await t.pump(const Duration(milliseconds: 450));
        await t.pumpAndSettle();
        await t.tap(find.byIcon(Icons.play_arrow_rounded));
        await t.pumpAndSettle();
        Future<void> swipe(bool forward) async {
          await t.dragFrom(
            Offset(forward ? 150 : 650, 200),
            Offset(forward ? 550 : -550, 0),
          );
          await t.pumpAndSettle();
        }

        await swipe(true);
        await swipe(false);
        expect(find.byType(Dialog), findsNothing);
        await swipe(true);
        expect(find.text(russian ? 'Demo ru' : 'Demo en'), findsOneWidget);
        final ok = russian ? 'Понятно' : 'Understood';
        await t.tap(find.text(ok));
        await t.pumpAndSettle();
        await swipe(false);
        expect(
          find.text(russian ? 'Дослушайте аят' : 'Please finish listening'),
          findsOneWidget,
        );
        expect(repo.last.page, 2);
        expect(player.started, hasLength(4));
        if (russian) {
          await t.pump(const Duration(minutes: 1));
        } else {
          player.finish();
          await t.pump();
        }
        await t.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        await swipe(false);
        expect(repo.last.page, 1);
        await t.pump(const Duration(seconds: 4));
      },
    );
  }
  testWidgets(
    'parallel Arabic stays regular when the translation uses iOS Bold Text',
    (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pumpWidget(
        MyApp(repository: VerseDownloads(), createPlayer: Player.new),
      );
      await t.pumpAndSettle();
      t
          .element(find.byType(ReaderBook))
          .read<QuranReaderBloc>()
          .add(const ToggleParallel(VerseDownloads.translation));
      await t.pumpAndSettle();
      final arabic = t
          .widgetList<RichText>(
            find.descendant(
              of: find.byType(ReversePage),
              matching: find.byType(RichText),
            ),
          )
          .map((w) => w.text.style)
          .whereType<TextStyle>()
          .where(
            (s) =>
                s.fontSize == R.parallelArabic &&
                [ReaderAssets.hafs, ReaderAssets.font].contains(s.fontFamily),
          );
      expect(arabic, isNotEmpty);
      expect(
        arabic.map((style) => style.fontWeight),
        everyElement(FontWeight.normal),
      );
      final translated = t.widget<RichText>(
        find.descendant(
          of: find.text('Demo 1:1'),
          matching: find.byType(RichText),
        ),
      );
      expect(translated.text.style?.fontWeight, FontWeight.bold);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
  testWidgets(
    'parallel reading scrolls through the page and restores the same Mushaf page',
    (t) async {
      final repo = VerseDownloads();
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      Future<void> toggle(String label) async {
        await t.tapAt(const Offset(300, 260));
        await t.pump(const Duration(milliseconds: 450));
        await t.pumpAndSettle();
        expect(
          t.getCenter(find.byTooltip(label)).dx,
          lessThan(t.getCenter(find.byTooltip('Settings')).dx),
        );
        final button = t.widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.translate_rounded),
        );
        expect(button.style?.backgroundColor, isNull);
        await t.tap(find.byTooltip(label));
        await t.pumpAndSettle();
      }

      await toggle('Verse-by-verse translation');
      await t.tap(find.text('Demo'));
      await t.pumpAndSettle();
      expect(find.text('Demo 1:1'), findsOneWidget);
      expect(find.text('TEST1 TEST2 TEST3', findRichText: true), findsWidgets);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -1000));
      await t.pumpAndSettle();
      expect(find.text('Demo 1:7').hitTestable(), findsOneWidget);
      final last = find.text('Demo 1:7');
      final before = t.getTopLeft(last);
      final downloads = repo.downloads;
      Future<void> flip() async {
        const point = Offset(300, 350);
        await t.tapAt(point);
        await t.pump(const Duration(milliseconds: 70));
        await t.tapAt(point);
        await t.pumpAndSettle();
      }

      await flip();
      expect(repo.last.back, isTrue);
      expect(t.widget<ReversePage>(find.byType(ReversePage)).parallel, isFalse);
      await flip();
      expect(repo.last.back, isFalse);
      expect(t.widget<ReversePage>(find.byType(ReversePage)).parallel, isTrue);
      expect(t.getTopLeft(last), before);
      expect(repo.downloads, downloads);
      await toggle('Back to Mushaf');
      expect(find.byType(VerseMarker), findsNWidgets(7));
      expect(repo.last.page, 1);
      expect(repo.last.back, isFalse);
      await toggle('Verse-by-verse translation');
      expect(find.text('Demo 1:1'), findsOneWidget);
      expect(repo.catalogCalls, 1);
      await t.drag(find.byType(PageView), const Offset(650, 0));
      await t.pumpAndSettle();
      expect(find.text('Demo 2:1'), findsOneWidget);
      expect(find.text('Demo 1:1'), findsNothing);
      await toggle('Back to Mushaf');
      expect(repo.last.page, 2);
    },
  );
  testWidgets('verse tafsir offers download and reopens from local storage', (
    t,
  ) async {
    final repo = VerseDownloads();
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    await t.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await t.tap(finder);
      await t.pumpAndSettle();
    }

    for (final verse in [3, 4]) {
      await t.longPress(find.byType(VerseMarker).at(verse - 1));
      await t.pumpAndSettle();
      await tap(find.byTooltip('Tafsir'));
      if (verse == 3) await tap(find.text('Test'));
      expect(find.text('Test 1:$verse'), findsOneWidget);
      expect(find.byType(VerseNote), findsOneWidget);
      await tap(find.byTooltip('Close').last);
      await tap(find.byTooltip('Close'));
    }
    expect(repo.catalogCalls, 1);
    expect(repo.downloads, 1);
    expect(repo.last.back, isFalse);
    expect(repo.last.edition, isNull);
  });
  testWidgets(
    'verse download cancellation and offline retry preserve selection',
    (t) async {
      final repo = VerseDownloads()..fail = true;
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      await t.longPress(find.byType(VerseMarker).at(2));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Tafsir'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close').last);
      await t.pumpAndSettle();
      expect(repo.downloads, 0);
      await t.tap(find.byTooltip('Tafsir'));
      await t.pumpAndSettle();
      await t.tap(find.text('Test'));
      await t.pumpAndSettle();
      repo.fail = false;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Test 1:3'), findsOneWidget);
      expect(repo.downloads, 2);
    },
  );
  testWidgets(
    'verse tools show only matching local notes without changing the page',
    (t) async {
      final repo = LocalVerseBooks();
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      await t.longPress(find.byType(VerseMarker).at(2));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Tafsir'));
      await t.pumpAndSettle();
      expect(find.text('Test 1:3'), findsOneWidget);
      expect(find.byType(VerseNote), findsOneWidget);
      await t.tap(find.byTooltip('Close').last);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(repo.last.back, isFalse);
      expect(repo.last.edition, isNull);
      await t.longPress(find.byType(VerseMarker).first);
      await t.pumpAndSettle();
      expect(find.byTooltip('Translation'), findsNothing);
      expect(find.byTooltip('Tafsir'), findsOneWidget);
      expect(
        t.getTopLeft(find.byTooltip('Play from this verse')).dy,
        greaterThan(t.getBottomLeft(find.byType(VerseMarker).first).dy),
      );
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(find.byTooltip('Play from this verse'), findsNothing);
    },
  );
  testWidgets(
    'long press selects a complete verse, then plays from that index',
    (t) async {
      final player = CompletingPlayer();
      final repo = Repository()
        ..last = const Position(
          informed: true,
          voice: (id: 1, name: 'Test', style: null),
        );
      await t.pumpWidget(MyApp(repository: repo, createPlayer: () => player));
      await t.pumpAndSettle();
      await t.longPress(find.text('TEST2').at(2));
      await t.pumpAndSettle();
      expect(find.text('1:3'), findsOneWidget);
      expect(find.byTooltip('Share verse'), findsOneWidget);
      expect(player.started, isEmpty);
      final highlight = t.element(find.byType(Original)).paper.highlight;
      final backgrounds = t.widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(Original),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        backgrounds.where(
          (c) => (c.decoration as BoxDecoration).color == highlight,
        ),
        hasLength(4),
      );
      await t.tap(find.byTooltip('Play from this verse'));
      await t.pumpAndSettle();
      expect(player.started, [leaf(1).refs[2]]);
      player.finish();
      await t.pump();
      await t.pumpAndSettle();
      expect(player.started.last, leaf(1).refs[3]);
      await t.longPress(find.byType(VerseMarker).at(5));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(player.started, hasLength(2));
    },
  );
  testWidgets(
    'verse marker preserves chapter and single play through reciter selection',
    (t) async {
      final player = CompletingPlayer();
      final repo = Repository()
        ..last = const Position(page: 604, informed: true, dark: false);
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: () => player,
        ),
      );
      await t.pumpAndSettle();
      await t.longPress(find.byType(VerseMarker).at(1));
      await t.pumpAndSettle();
      expect(find.text('113:1'), findsOneWidget);
      await t.tap(find.byTooltip('Только этот аят'));
      await t.pumpAndSettle();
      await t.tap(find.text('Муратталь'));
      await t.pumpAndSettle();
      expect(player.started, [leaf(604).refs[1]]);
      player.finish();
      await t.pump();
      await t.pumpAndSettle();
      expect(player.started, hasLength(1));
    },
  );
  testWidgets(
    'last verse turns the page once and continues with the same reciter',
    (t) async {
      final player = CompletingPlayer();
      const voice = (id: 1, name: 'Test', style: null);
      final repo = Repository()
        ..last = const Position(informed: true, voice: voice);
      await t.pumpWidget(MyApp(repository: repo, createPlayer: () => player));
      await t.pumpAndSettle();
      final book = t.element(find.byType(ReaderBook));
      Future<void> finish() async {
        player.finish();
        player.events.add(Playback.ended);
        await t.pump();
        await t.pumpAndSettle();
      }

      final last = leaf(1).refs.last;
      playVerse(book, voice, startAt: last, only: true);
      await t.pumpAndSettle();
      await finish();
      expect(repo.last.page, 1);
      playVerse(book, voice, startAt: last);
      await t.pumpAndSettle();
      await finish();
      expect(repo.last.page, 2);
      expect(player.started, [last, last, leaf(2).refs.first]);
      await finish();
      expect(player.started.last, leaf(2).refs[1]);
      expect(repo.last.page, 2);
      expect(find.byType(Dialog), findsNothing);
    },
  );
  test(
    'wait for the next page and skip an already played continuation',
    () async {
      final player = CompletingPlayer();
      final audio = QuranAudioBloc(Repository(), player);
      addTearDown(audio.close);
      const voice = (id: 1, name: 'Test', style: null);
      final refs = leaf(1).refs;
      audio.add(Listen(refs, voice, refs.length - 1, page: 1));
      await settle();
      player.finish();
      await settle();
      expect(audio.state.nextPage, 2);
      audio.add(AudioPageChanged(null, page: 2));
      await settle();
      expect(audio.state.active, isNull);
      audio.add(AudioPageChanged([refs.last, ...leaf(2).refs], page: 2));
      await settle();
      expect(player.started, [refs.last, leaf(2).refs.first]);
      expect(audio.state.recording?.voice, voice);
    },
  );
  test('repeat and the final page never request another page', () {
    final end = AudioState(
      status: Playback.ended,
      page: Mushaf.last,
      queue: leaf(604).refs,
      index: 2,
    );
    expect(end.nextPage, isNull);
    expect(end.copyWith(page: 1, repeat: true).nextPage, isNull);
    expect(end.copyWith(page: 1, status: Playback.paused).nextPage, isNull);
  });
  test('a menu pins controls, accessibility disables the hide timer', () async {
    final b = QuranReaderBloc(
      ReadPage(Repository()),
      timeout: const Duration(milliseconds: 30),
    )..add(OpenReader());
    addTearDown(b.close);
    await settle();
    b
      ..add(Touch())
      ..add(const Pin(true));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(b.state.panels, isTrue);
    b.accessible(true);
    b.add(const Pin(false));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(b.state.panels, isTrue);
    b.accessible(false);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(b.state.panels, isFalse);
  });
  for (final (edition, family) in [
    (Mushaf.kfgqpc, ReaderAssets.hafs),
    (Mushaf.id, ReaderAssets.font),
  ]) {
    testWidgets(
      'iOS Bold Text preserves regular $family glyphs and bold interface labels',
      (t) async {
        t.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(boldText: true);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final repo = FontProbe(edition)
          ..last = const Position(page: 440, informed: true);
        await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
        await t.pumpAndSettle();
        final text = t
            .widgetList<RichText>(
              find.descendant(
                of: find.byType(Original),
                matching: find.byType(RichText),
              ),
            )
            .map((w) => w.text.style)
            .whereType<TextStyle>();
        for (final font in [family, ReaderAssets.surahNames]) {
          final weights = text
              .where((s) => s.fontFamily == font)
              .map((s) => s.fontWeight);
          expect(weights, isNotEmpty);
          expect(weights, everyElement(FontWeight.normal));
        }
        final folio = t.widget<RichText>(
          find.descendant(
            of: find.text('440'),
            matching: find.byType(RichText),
          ),
        );
        expect(folio.text.style?.fontWeight, FontWeight.bold);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }
  for (final viewport in [const Size(440, 956), const Size(956, 440)]) {
    testWidgets('pinch, pan, restore and turn the page at $viewport', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = viewport;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      final repo = Repository()..last = const Position(page: 2, informed: true);
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      final viewer = find.byType(InteractiveViewer);
      final center = t.getCenter(viewer);
      final line = find.byType(ArabicLine).first;
      final initial = t.getRect(line);

      Future<void> pinch(double start, double end) async {
        final left = await t.startGesture(center - Offset(start, 0));
        final right = await t.startGesture(center + Offset(start, 0));
        for (var step = 1; step <= 16; step++) {
          final radius = Offset(start + (end - start) * step / 16, 0);
          await left.moveTo(center - radius);
          await right.moveTo(center + radius);
          await t.pump(const Duration(milliseconds: 32));
        }
        await left.up();
        await right.up();
        await t.pumpAndSettle();
      }

      await pinch(40, 140);
      expect(t.getRect(line).width, greaterThan(initial.width * 1.5));
      final enlarged = t.getRect(line);
      await t.dragFrom(center, const Offset(120, 40));
      await t.pumpAndSettle();
      expect(t.getRect(line).left, greaterThan(enlarged.left));
      expect(repo.last.page, 2);
      await pinch(160, 20);
      expect(t.getRect(line).width, closeTo(initial.width, .01));
      expect(t.getRect(line).left, closeTo(initial.left, .01));
      await t.dragFrom(center, Offset(viewport.width * .75, 0));
      await t.pumpAndSettle();
      expect(repo.last.page, 3);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('rotation keeps a centered, proportional Mushaf page', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    });
    const portrait = Size(440, 956);
    t.view.physicalSize = portrait;
    final repo = Repository()..last = const Position(page: 440, informed: true);
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    await t.pumpAndSettle();
    final banner = find.byType(SurahBanner);
    final original = t.getRect(banner);
    t.view.physicalSize = portrait.flipped;
    await t.pumpAndSettle();
    final area = t.getRect(find.byType(Original));
    final frame = t.getRect(banner);
    expect(frame.center.dx, closeTo(area.center.dx, .1));
    expect(frame.size.aspectRatio, closeTo(original.size.aspectRatio, .1));
    expect(find.byType(VerseMarker), findsNWidgets(13));
    for (final line in find.byType(ArabicLine).evaluate()) {
      final rect = t.getRect(find.byWidget(line.widget));
      expect(rect.left, greaterThanOrEqualTo(frame.left - .1));
      expect(rect.right, lessThanOrEqualTo(frame.right + .1));
      expect(rect.bottom, lessThanOrEqualTo(area.bottom + .1));
    }
    t.view.physicalSize = portrait;
    await t.pumpAndSettle();
    expect(t.getRect(banner), original);
    expect(repo.last.page, 440);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'short pages start high and missing opening text leaves no empty row',
    (t) async {
      t.view.physicalSize = const Size(440, 956);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      final repo = ShortSpread()
        ..last = const Position(page: 2, informed: true);
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      final banner = t.getRect(find.byType(SurahBanner));
      final first = find.byType(ArabicLine).first;
      expect(
        banner.top - t.getRect(find.byType(Original)).top,
        lessThan(banner.height),
      );
      expect(t.getRect(first).top - banner.bottom, lessThan(banner.height / 3));
      expect(t.widget<ArabicLine>(first).centered, isTrue);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'synthetic layout shows an explicit opening and thirteen verse markers',
    (t) async {
      t.view.physicalSize = const Size(390, 790);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      final repo = Repository()
        ..last = const Position(page: 440, informed: true, dark: false);
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: Player.new,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Demo 2'), findsOneWidget);
      expect(find.text('Джуз 1'), findsOneWidget);
      expect(find.byType(SurahBanner), findsOneWidget);
      expect(find.byType(ArabicLine), findsNWidgets(13));
      expect(find.byType(VerseMarker), findsNWidgets(13));
      final opening = find.descendant(
        of: find.byType(Basmala),
        matching: find.byType(Text),
      );
      expect(
        t.widget<Text>(opening).semanticsLabel,
        leaf(1).words
            .where((w) => w.ref.ayah == 1 && !w.end)
            .map((w) => w.text)
            .join(' '),
      );
      expect(t.widget<Text>(opening).data, '\ufdfd');
      expect(
        find.descendant(
          of: find.byType(ArabicLine),
          matching: find.byType(FittedBox),
        ),
        findsNothing,
      );
      final numbers = t.widgetList<Text>(
        find.descendant(
          of: find.byType(VerseMarker),
          matching: find.byType(Text),
        ),
      );
      expect(
        numbers.map((label) => label.style?.fontFamily),
        everyElement(ReaderAssets.font),
      );
      expect(
        numbers.map((label) => label.style?.fontSize).toSet(),
        hasLength(1),
      );
      expect(
        t
            .widgetList<ArabicLine>(find.byType(ArabicLine))
            .map((line) => line.style.fontSize)
            .toSet(),
        hasLength(1),
      );
      expect(
        List.generate(
          13,
          (i) => t.getSize(find.byType(VerseMarker).at(i)),
        ).toSet(),
        hasLength(1),
      );
      final marker = t.getSize(find.byType(VerseMarker).first);
      expect(marker.width, lessThan(marker.height));
      final paper = find.ancestor(
        of: find.byType(Original),
        matching: find.byType(ReaderPaper),
      );
      final background =
          t
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: paper,
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(background.color, Colors.white);
      expect(background.gradient, isNull);
      expect(t.getTopLeft(find.text('440')).dx, lessThan(25));
      expect(
        Theme.of(t.element(find.byType(Original))).brightness,
        Brightness.light,
      );
    },
  );
  testWidgets(
    'each double tap crosses one edge at halfway without mirrored text',
    (t) async {
      final repo = Repository();
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: Player.new,
        ),
      );
      await t.pumpAndSettle();
      for (final target in [true, false]) {
        const point = Offset(305, 353);
        await t.tapAt(point);
        await t.pump(const Duration(milliseconds: 70));
        await t.tapAt(point);
        await t.pump();
        await t.pump();
        final scales = <double>[];
        for (int i = 1; i <= 10; i++) {
          await t.pump(R.flip ~/ 10);
          final turn = find
              .descendant(
                of: find.byType(PageRotation),
                matching: find.byType(Transform),
              )
              .first;
          scales.add(t.widget<Transform>(turn).transform.entry(0, 0));
          if (i != 5) {
            expect(
              t.widget<ReaderPaper>(find.byType(ReaderPaper)).back,
              i < 5 ? !target : target,
            );
          }
        }
        expect(scales[4].abs(), lessThan(.02));
        expect(scales.every((s) => s >= -0.001), isTrue);
        expect(
          scales.take(5).toList().reversed.toList(),
          orderedEquals(scales.take(5).toList()..sort()),
        );
        expect(scales.skip(5), orderedEquals(scales.skip(5).toList()..sort()));
        await t.pumpAndSettle();
        expect(repo.last.page, 1);
        expect(repo.last.back, target);
      }
    },
  );
  testWidgets('accessible flip skips motion and restores the selected side', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final repo = Repository()
      ..last = const Position(
        informed: true,
        back: true,
        page: 2,
        edition: sample,
      );
    await t.pumpWidget(
      MyApp(
        startLocale: AppLocales.russian,
        repository: repo,
        createPlayer: Player.new,
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(ReversePage), findsOneWidget);
    expect(find.textContaining('Sample 2/1'), findsOneWidget);
    expect(find.byType(WoodChoice), findsNWidgets(2));
    expect(
      find.widgetWithText(WoodControl, 'Вернуться к мусхафу'),
      findsOneWidget,
    );
    expect(
      t.widget<WoodChoice>(find.widgetWithText(WoodChoice, 'Тафсир')).selected,
      isTrue,
    );
    await t.tapAt(const Offset(330, 221));
    await t.pump(const Duration(milliseconds: 70));
    await t.tapAt(const Offset(330, 221));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(Original), findsOneWidget);
    expect(repo.last.back, isFalse);
    expect(repo.last.page, 2);
  });
  for (final reduced in [false, true]) {
    testWidgets(
      'reader bars bounce at both edges unless motion is reduced ($reduced)',
      (t) async {
        t.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        await t.pumpWidget(
          MyApp(repository: Repository(), createPlayer: Player.new),
        );
        await t.pumpAndSettle();
        const point = Offset(300, 260);
        Future<void> toggle() async {
          await t.tapAt(point);
          await t.pump(const Duration(milliseconds: 400));
          await t.pump();
        }

        await toggle();
        final top = find.byType(Panel).first;
        final bottom = find.byType(Panel).last;
        await t.pump(R.panelIn * .65);
        final enteringTop = t.getCenter(top).dy;
        final enteringBottom = t.getCenter(bottom).dy;
        await t.pumpAndSettle();
        final topY = t.getCenter(top).dy;
        final bottomY = t.getCenter(bottom).dy;
        expect(enteringTop, reduced ? equals(topY) : greaterThan(topY));
        expect(enteringBottom, reduced ? equals(bottomY) : lessThan(bottomY));
        await toggle();
        if (!reduced) {
          await t.pump(R.panelOut * .35);
          expect(t.getCenter(top).dy, greaterThan(topY));
          expect(t.getCenter(bottom).dy, lessThan(bottomY));
          await t.pumpAndSettle();
        }
        expect(find.byType(Panel), findsNothing);
      },
    );
  }
  testWidgets(
    'panels hide after 4 seconds, double tap flips, RTL swipe stays on reverse',
    (t) async {
      final repo = Repository();
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: Player.new,
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(Original), findsOneWidget);
      const point = Offset(300, 260);
      await t.tapAt(point);
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(find.byType(ReaderControls), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      expect(find.byType(ReaderControls), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(find.byType(ReaderControls), findsNothing);
      await t.tapAt(point);
      await t.pump(const Duration(milliseconds: 70));
      await t.tapAt(point);
      await t.pumpAndSettle();
      expect(find.byType(ReaderControls), findsNothing);
      expect(find.byType(ReversePage), findsOneWidget);
      await t.dragFrom(const Offset(150, 230), const Offset(550, 0));
      await t.pumpAndSettle();
      expect(repo.last.page, 2);
      expect(repo.last.back, true);
      await t.tap(find.text('Тафсир'));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.text('Test'));
      await t.pumpAndSettle();
      expect(find.textContaining('Sample 2/1'), findsOneWidget);
      await t.dragFrom(point, const Offset(0, -330));
      await t.pumpAndSettle();
      expect(repo.last.page, 2);
      await t.tap(find.text('Вернуться к мусхафу'));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.dragFrom(const Offset(150, 230), const Offset(550, 0));
      await t.pumpAndSettle();
      expect(repo.last.page, 3);
    },
  );
  test('chapter metadata accepts known places and omits unknown values', () {
    final data = syntheticChapters();
    final rows = data['chapters'] as List;
    rows[0]['revelation_place'] = 'makkah';
    rows[1]['revelation_place'] = 'madinah';
    rows[2]['revelation_place'] = 'unknown';
    final chapters = decodeChapters(data);
    expect(chapters.take(4).map((c) => c.place), [
      RevelationPlace.makkah,
      RevelationPlace.madinah,
      null,
      null,
    ]);
  });
  test('verse keys are exact and folding preserves display text', () {
    final hit = VerseHit(
      (surah: 2, ayah: 15),
      3,
      'أُسْلُوب تَجْرِيبِي',
      spelling: 'بديل',
    );
    for (final q in ['2:15', '٢:١٥', '۲ : ۱۵', 'اسلوب تجريبي', 'بديل']) {
      expect(VerseHit.find([hit], q), [hit]);
    }
    for (final q in ['2:1', '1:15', 'َ', '2:']) {
      expect(VerseHit.find([hit], q), isEmpty);
    }
    expect(hit.text, 'أُسْلُوب تَجْرِيبِي');
  });
  for (final dark in [false, true]) {
    testWidgets(
      'verse tab finds, opens and highlights the selected verse dark=$dark',
      (t) async {
        final repo = Repository()..last = Position(informed: true, dark: dark);
        await t.pumpWidget(
          MyApp(
            startLocale: AppLocales.russian,
            repository: repo,
            createPlayer: Player.new,
          ),
        );
        await t.pumpAndSettle();
        final reader = t
            .element(find.byType(ReaderBook))
            .read<QuranReaderBloc>();
        await t.tapAt(const Offset(300, 260));
        await t.pump(const Duration(milliseconds: 450));
        await t.pumpAndSettle();
        final messenger = t.binding.defaultBinaryMessenger;
        const haptics = MethodChannel('al_furqan/haptics');
        final impacts = <String>[];
        messenger.setMockMethodCallHandler(haptics, (call) async {
          impacts.add(call.method);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(haptics, null));
        await t.tap(find.byTooltip('Суры'));
        await t.pumpAndSettle();
        final field = find.byType(TextField);
        Future<void> checkCaret() async {
          expect(
            t.widget<TextField>(field).decoration!.hintStyle!.fontWeight,
            FontWeight.w300,
          );
          await t.tap(field);
          await t.pumpAndSettle();
          final paint = find
              .descendant(
                of: find.byType(SearchCaret),
                matching: find.byType(CustomPaint),
              )
              .first;
          Rect caret() {
            final canvas = TestRecordingCanvas();
            t
                .widget<CustomPaint>(paint)
                .foregroundPainter!
                .paint(canvas, t.getSize(paint));
            return (canvas.invocations
                        .singleWhere(
                          (i) => i.invocation.memberName == #drawRRect,
                        )
                        .invocation
                        .positionalArguments
                        .first
                    as RRect)
                .outerRect;
          }

          await t.pump(R.caretPause);
          await t.pump();
          final full = caret();
          expect(full.height, greaterThan(0));
          await t.pump(R.caretCycle ~/ 2);
          expect(caret().center, full.center);
          expect(caret().height, closeTo(0, 0.01));
          await t.pump(R.caretCycle ~/ 2);
          expect(caret(), full);
        }

        await checkCaret();
        await t.enterText(field, '114');
        await t.pumpAndSettle();
        await t.tap(find.text('Аяты'));
        await t.pumpAndSettle();
        expect(impacts, ['click', 'click']);
        expect(find.byTooltip('Голосовой поиск'), findsOneWidget);
        expect(find.text('2:15'), findsNothing);
        await checkCaret();
        await t.enterText(field, '٢');
        await t.pumpAndSettle();
        expect(find.byTooltip('Голосовой поиск'), findsOneWidget);
        expect(find.text('2:15'), findsNothing);
        expect(impacts, hasLength(2));
        await t.enterText(field, 'اختبار');
        await t.pumpAndSettle();
        expect(find.text('اختِبار تجريبي'), findsOneWidget);
        await t.tap(find.byTooltip('Очистить поиск'));
        await t.pumpAndSettle();
        expect(find.byTooltip('Голосовой поиск'), findsOneWidget);
        expect(find.text('اختِبار تجريبي'), findsNothing);
        expect(impacts, hasLength(3));
        await t.tap(find.text('Суры'));
        await t.pumpAndSettle();
        expect(find.text('Demo 114'), findsOneWidget);
        await t.tap(find.text('Аяты'));
        await t.pumpAndSettle();
        await t.enterText(field, '٢:١٥');
        await t.pumpAndSettle();
        await t.tap(find.text('2:15'));
        await t.pumpAndSettle();
        expect(impacts, hasLength(6));
        expect(repo.last.page, 3);
        expect(reader.state.focus?.ref, leaf(3).refs.last);
        await t.pump(R.autoHide);
        await t.pumpAndSettle();
        expect(reader.state.focus, isNull);
      },
    );
  }
  testWidgets(
    'verse history persists, replays and deletes only requested searches',
    (t) async {
      final store = LocalVerseHistory(Memory());
      Future<void> open() async {
        await t.pumpWidget(
          MyApp(
            repository: Repository(),
            createPlayer: Player.new,
            verseHistory: store,
            startLocale: AppLocales.russian,
          ),
        );
        await t.pumpAndSettle();
        unawaited(
          showChoices(
            t.element(find.byType(ReaderBook)),
            Menu.chapters,
            go: (n, {verse}) {},
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('Аяты'));
        await t.pumpAndSettle();
      }

      Future<void> clearField() async {
        await t.tap(find.byTooltip('Очистить поиск'));
        await t.pumpAndSettle();
      }

      await open();
      final field = find.byType(TextField);
      expect(find.text('Недавние поиски'), findsNothing);
      for (final q in ['Demo', 'اختبار', 'absent', 'Demo']) {
        await t.enterText(field, q);
        await t.pumpAndSettle();
        await clearField();
      }
      expect(await store.recentQueries(), ['Demo', 'اختبار']);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await open();
      expect(find.text('Недавние поиски'), findsOneWidget);
      expect(
        t.getCenter(find.text('Demo')).dy,
        lessThan(t.getCenter(find.text('اختبار')).dy),
      );
      await t.tap(find.text('اختبار'));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field).controller!.text, 'اختبار');
      expect(find.text('اختِبار تجريبي'), findsOneWidget);
      await clearField();
      expect(await store.recentQueries(), ['اختبار', 'Demo']);
      await t.tap(find.byTooltip('Удалить').first);
      await t.pumpAndSettle();
      expect(find.text('اختبار'), findsNothing);
      expect(await store.recentQueries(), ['Demo']);
      await t.tap(find.text('Очистить всё'));
      await t.pumpAndSettle();
      expect(await store.recentQueries(), isEmpty);
      expect(find.text('Недавние поиски'), findsNothing);
      expect(find.byTooltip('Голосовой поиск'), findsOneWidget);
    },
  );
  testWidgets('search indicator travels smoothly and reverses on a rapid tap', (
    t,
  ) async {
    await t.pumpWidget(
      MyApp(
        repository: Repository(),
        createPlayer: Player.new,
        startLocale: AppLocales.russian,
      ),
    );
    await t.pumpAndSettle();
    await t.tapAt(const Offset(300, 260));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Суры'));
    await t.pumpAndSettle();
    final chapters = find.text('Суры');
    final verses = find.text('Аяты');
    final indicator = find.byKey(const ValueKey('search-indicator'));
    double x() => t.getCenter(indicator).dx;
    final start = x();
    final end = t.getCenter(verses).dx;
    await t.tap(verses);
    await t.pump();
    await t.pump(R.searchSwitch ~/ 2);
    final middle = x();
    expect(middle, greaterThan(start));
    expect(middle, lessThan(end));
    await t.tap(chapters);
    await t.pump();
    expect(x(), closeTo(middle, 1));
    await t.pumpAndSettle();
    expect(x(), closeTo(start, 1));
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Голосовой поиск'), findsNothing);
    await t.tap(verses);
    await t.pumpAndSettle();
    expect(x(), closeTo(end, 1));
    expect(find.byTooltip('Голосовой поиск'), findsOneWidget);
  });
  test('speech meter gates silence and scales platform levels', () {
    expect(normalizeSpeechLevel(-60, TargetPlatform.iOS), 0);
    expect(normalizeSpeechLevel(-35, TargetPlatform.iOS), .5);
    expect(normalizeSpeechLevel(-10, TargetPlatform.iOS), 1);
    expect(
      normalizeSpeechLevel(double.negativeInfinity, TargetPlatform.iOS),
      0,
    );
    expect(normalizeSpeechLevel(0, TargetPlatform.android), 0);
    expect(normalizeSpeechLevel(6, TargetPlatform.android), .5);
    expect(normalizeSpeechLevel(14, TargetPlatform.android), 1);
  });
  testWidgets(
    'Arabic dictation waits for a pause, inserts only final text and cancels on exit',
    (t) async {
      const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
      final messenger = t.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      var permission = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'initialize' => permission,
          'locales' => ['en_US:English', 'ar_SA:Arabic'],
          'listen' => true,
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      Future<void> send(String method, Object value) async {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method, value)),
          (_) {},
        );
        await t.pump();
      }

      Future<void> say(String words, {bool finalResult = false}) => send(
        'textRecognition',
        jsonEncode({
          'alternates': [
            {'recognizedWords': words, 'confidence': 1},
          ],
          'resultType': finalResult ? 2 : 0,
        }),
      );
      await t.pumpWidget(
        MyApp(
          repository: Repository(),
          createPlayer: Player.new,
          startLocale: AppLocales.russian,
        ),
      );
      await t.pumpAndSettle();
      await t.tapAt(const Offset(300, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Суры'));
      await t.pumpAndSettle();
      final button = find.byTooltip('Голосовой поиск');
      expect(button, findsNothing);
      await t.tap(find.text('Аяты'));
      await t.pumpAndSettle();
      expect(calls, isEmpty);
      final field = find.byType(TextField);
      expect(t.getCenter(button).dx, t.getCenter(field).dx);
      final center = t.getCenter(button);
      expect(find.descendant(of: field, matching: button), findsNothing);
      expect(Directionality.of(t.element(field)), TextDirection.rtl);
      final hint = t.widget<TextField>(field).decoration!.hintText!;
      final paragraph = t.renderObject<RenderParagraph>(find.text(hint));
      final glyphs = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: hint.length),
      );
      final right = glyphs
          .map((box) => box.right)
          .reduce((a, b) => a > b ? a : b);
      expect(right, closeTo(paragraph.size.width, 1));
      String text() => t.widget<TextField>(field).controller!.text;
      await t.enterText(field, 'old');
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
      expect(
        find.textContaining('Проверьте доступ к микрофону'),
        findsOneWidget,
      );
      expect(text(), 'old');
      permission = true;
      await t.tap(button);
      await t.pumpAndSettle();
      expect(calls.last.method, 'listen');
      expect(calls.last.arguments['localeId'], 'ar_SA');
      await send('notifyStatus', 'listening');
      await say('', finalResult: true);
      await t.pumpAndSettle();
      final retry = button;
      expect(t.getCenter(retry), center);
      expect(
        t.getTopLeft(find.text('Повторить')).dy,
        greaterThan(t.getBottomLeft(button).dy),
      );
      expect(find.text('Повторить'), findsOneWidget);
      expect(t.getSize(retry), const Size.square(R.waveMic));
      expect(t.getCenter(retry).dy, greaterThan(t.getCenter(field).dy));
      expect(text(), 'old');
      await t.tap(retry);
      await t.pumpAndSettle();
      expect(calls.last.method, 'listen');
      await send('notifyStatus', 'listening');
      await say('no match', finalResult: true);
      await t.pumpAndSettle();
      expect(find.text('Ничего не найдено'), findsOneWidget);
      expect(text(), 'no match');
      await t.tap(retry);
      await t.pumpAndSettle();
      expect(calls.last.method, 'listen');
      expect(retry, findsNothing);
      await send('notifyStatus', 'listening');
      await t.pump();
      double height() {
        final wave = find
            .descendant(
              of: find.byType(VoiceWaveform),
              matching: find.byType(CustomPaint),
            )
            .first;
        final canvas = TestRecordingCanvas();
        t.widget<CustomPaint>(wave).painter!.paint(canvas, t.getSize(wave));
        final bar = canvas.invocations
            .firstWhere((i) => i.invocation.memberName == #drawLine)
            .invocation
            .positionalArguments;
        return (bar[1] as Offset).dy - (bar[0] as Offset).dy;
      }

      final rest = height();
      final disc = find.descendant(
        of: find.byType(VoiceMicDisc),
        matching: find.byType(ClipOval),
      );
      expect(t.getCenter(disc), center);
      expect(t.getSize(disc), const Size.square(R.waveMic));
      expect(
        find.descendant(of: disc, matching: find.byType(WoodSurface)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: disc, matching: find.byIcon(Icons.mic_rounded)),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      final mask = find.descendant(of: disc, matching: find.byType(ShaderMask));
      expect(mask, findsOneWidget);
      final pulse =
          t
                  .widget<AnimatedBuilder>(
                    find.descendant(
                      of: disc,
                      matching: find.byWidgetPredicate(
                        (widget) =>
                            widget is AnimatedBuilder &&
                            widget.animation is AnimationController &&
                            (widget.animation as AnimationController)
                                    .duration ==
                                R.micPulse,
                      ),
                    ),
                  )
                  .animation
              as AnimationController;
      await t.pump();
      await t.pump(R.micPulse ~/ 2);
      expect(pulse.value, closeTo(0.5, 0.01));
      await t.pump(R.micPulse ~/ 2);
      expect(pulse.value, closeTo(1, 0.01));
      await t.pump(R.micPulse);
      expect(pulse.value, closeTo(0, 0.01));
      await t.pump(R.micPulse ~/ 2);
      expect(pulse.value, closeTo(0.5, 0.01));
      await send('soundLevelChange', 10.0);
      await t.pump();
      await t.pump(R.waveAttack);
      expect(height(), greaterThan(rest));
      await send('soundLevelChange', 0.0);
      await t.pump(R.waveTravel + R.waveRelease);
      expect(height(), rest);
      await say('اختبار');
      await t.pump(const Duration(seconds: 1));
      await say('اختبار تجريبي');
      await t.pump(const Duration(milliseconds: 1500));
      expect(calls.last.method, 'listen');
      expect(text(), 'no match');
      await t.pump(const Duration(milliseconds: 110));
      expect(calls.last.method, 'stop');
      await say('اختبار، تجريبي.', finalResult: true);
      await t.pumpAndSettle();
      expect(mask, findsNothing);
      expect(text(), 'اختبار تجريبي');
      expect(find.text('اختِبار تجريبي'), findsOneWidget);
      // A second, empty recording must leave the last successful search visible.
      await t.tap(button);
      await t.pumpAndSettle();
      await send('notifyStatus', 'listening');
      await t.pump();
      await t.pump();
      await t.tap(find.byTooltip('Завершить диктовку'));
      await t.pumpAndSettle();
      await say('', finalResult: true);
      await t.pumpAndSettle();
      expect(text(), 'اختبار تجريبي');
      expect(find.text('اختِبار تجريبي'), findsOneWidget);
      expect(find.text('Повторить'), findsNothing);
      await t.tap(find.byTooltip('Очистить поиск'));
      await t.pumpAndSettle();
      expect(find.text('اختبار تجريبي'), findsOneWidget);
      expect(find.text('no match'), findsNothing);
      await t.tap(find.text('اختبار تجريبي'));
      await t.pumpAndSettle();
      expect(text(), 'اختبار تجريبي');
      expect(find.text('اختِبار تجريبي'), findsOneWidget);
      await t.tap(button);
      await t.pumpAndSettle();
      await send('notifyStatus', 'listening');
      await t.pump();
      await t.pump();
      await t.tap(find.byTooltip('Завершить диктовку'));
      await t.pumpAndSettle();
      expect(calls.last.method, 'stop');
      await say('اختبار', finalResult: true);
      await t.pumpAndSettle();
      expect(text(), 'اختبار');
      await t.tap(button);
      await t.pumpAndSettle();
      await send('notifyStatus', 'listening');
      await t.tap(find.text('Суры'));
      await t.pumpAndSettle();
      expect(calls.last.method, 'cancel');
      await say('late', finalResult: true);
      await t.tap(find.text('Аяты'));
      await t.pumpAndSettle();
      expect(text(), 'اختبار');
    },
  );
  testWidgets(
    'chapter search leaves space above both tabs and fits the keyboard',
    (t) async {
      final repo = Repository()
        ..last = const Position(informed: true, page: 2, marks: {3});
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: Player.new,
        ),
      );
      await t.pumpAndSettle();
      final c = t.element(find.byType(ReaderBook));
      expect([1, 2, 5, 11, 12, 21, 24, 111].map(c.verseCount), [
        '1 аят',
        '2 аята',
        '5 аятов',
        '11 аятов',
        '12 аятов',
        '21 аят',
        '24 аята',
        '111 аятов',
      ]);
      await t.tapAt(const Offset(300, 260));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.tap(
        find
            .descendant(
              of: find.byTooltip('Суры'),
              matching: find.textContaining('TEST'),
            )
            .first,
      );
      await t.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      final height = t.getSize(find.byType(ReaderBook)).height;
      final top = t.getTopLeft(sheet).dy;
      expect(top / height, inInclusiveRange(.12, .16));
      await t.tap(find.text('Аяты'));
      await t.pumpAndSettle();
      expect(t.getTopLeft(sheet).dy, closeTo(top, 1));
      await t.tap(find.text('Суры'));
      await t.pumpAndSettle();
      expect(find.text('Закладки'), findsOneWidget);
      t.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(t.view.resetViewInsets);
      await t.enterText(find.byType(TextField), '114');
      await t.pumpAndSettle();
      expect(find.text('Demo 114'), findsOneWidget);
      expect(find.text('15 аятов'), findsOneWidget);
      await t.tap(find.byTooltip('Очистить поиск'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'demo 114');
      await t.pumpAndSettle();
      await t.tap(find.text('Demo 114'));
      await t.pumpAndSettle();
      expect(repo.last.page, 1);
    },
  );
  for (final rtl in [false, true]) {
    testWidgets(
      'translation shelves wrap, search authors and select books rtl=$rtl',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final repo = ShelfCatalog()..last = Position(informed: true, dark: rtl);
        await t.pumpWidget(
          MyApp(
            repository: repo,
            createPlayer: Player.new,
            startLocale: rtl ? const Locale('ar') : AppLocales.english,
          ),
        );
        await t.pumpAndSettle();
        final picked = pickEdition(
          t.element(find.byType(ReaderBook)),
          Menu.translation,
        );
        await t.pumpAndSettle();
        final books = find.byType(EditionBook);
        expect(books, findsNWidgets(5));
        Offset center(int i) => t.getCenter(books.at(i));
        expect(center(0).dy, center(2).dy);
        expect(center(3).dy, greaterThan(center(0).dy));
        expect(center(0).dx > center(1).dx, rtl);
        await t.enterText(find.byType(TextField), 'author 4');
        await t.pumpAndSettle();
        expect(books, findsOneWidget);
        await t.tap(find.text('Demo 4'));
        await t.pumpAndSettle();
        expect((await picked)?.id, '4');
      },
    );
  }
  testWidgets(
    'reciter initials skip transliteration marks and preserve selection',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReciterAvatar(
              name: "Demo al-'Example",
              identity: 'demo',
              selected: true,
            ),
          ),
        ),
      );
      expect(find.text('DE'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    },
  );
  testWidgets('a saved tafsir remains selectable when the catalog is offline', (
    t,
  ) async {
    final repo = OfflineBooks()
      ..last = const Position(informed: true, back: true);
    await t.pumpWidget(
      MyApp(
        startLocale: AppLocales.russian,
        repository: repo,
        createPlayer: Player.new,
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Тафсир'));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    expect(find.text('Скачано'), findsOneWidget);
    await t.tap(find.text('Test'));
    await t.pumpAndSettle();
    expect(repo.last.edition, sample);
    expect(repo.last.back, isTrue);
  });
  testWidgets(
    'edition search matches language and author and clears empty results',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.view.resetViewInsets();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final repo = Repository()
        ..last = const Position(informed: true, back: true, dark: false);
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: Player.new,
        ),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Тафсир'));
      await t.pumpAndSettle();
      await t.tap(find.text('Тафсир'));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      expect(find.text('Русский'), findsOneWidget);
      t.view.viewInsets = const FakeViewPadding(bottom: 240);
      await t.enterText(find.byType(TextField), 'РУС tes');
      await t.pumpAndSettle();
      expect(find.text('Test'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'absent');
      await t.pumpAndSettle();
      expect(find.text('Ничего не найдено'), findsOneWidget);
      await t.tap(find.byTooltip('Очистить поиск'));
      await t.pumpAndSettle();
      expect(find.text('Test'), findsOneWidget);
      await t.tap(find.byTooltip('Закрыть'));
      await t.pumpAndSettle();
      expect(repo.last.edition, isNull);
    },
  );
  testWidgets(
    'restore light theme at last page, enlarged text on compact device',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final repo = Repository()
        ..last = const Position(informed: true, dark: false, page: 604);
      await t.pumpWidget(
        MyApp(
          startLocale: AppLocales.russian,
          repository: repo,
          createPlayer: Player.new,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('604'), findsOneWidget);
      expect(
        Theme.of(t.element(find.byType(Original))).brightness,
        Brightness.light,
      );
      await t.tapAt(const Offset(100, 200));
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 4));
    },
  );
}

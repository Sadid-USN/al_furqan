import 'dart:async';

import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/audio_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/controls.dart';
import 'package:al_furqan/Feature/presentation/reader/paper.dart';
import 'package:al_furqan/Feature/presentation/reader/reader_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/quran_reader_page.dart';
import 'package:al_furqan/Feature/presentation/reader/ornament.dart';
import 'package:al_furqan/core/reader/design.dart';
import 'package:al_furqan/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'synthetic.dart';

Leaf leaf(int n) => decodePage(envelope(fixture(n)), n);
const sample = (name: 'Test', id: 'sample', language: 'test', tafsir: true);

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

class Repository extends Fake implements ReaderRepository {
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
  Future<Recording> recording(Verse ref, Voice voice) async => (
    id: 1,
    ref: ref,
    voice: voice,
    url: Uri.https('example.org'),
    times: const <WordTime>[],
  );
}

class Player extends Fake implements Recitation {
  final events = StreamController<Playback>.broadcast();
  @override
  Stream<Playback> get status => events.stream;
  @override
  Future<void> dispose() => events.close();
  @override
  Future<void> pause() async => events.add(Playback.paused);
  @override
  Future<void> resume() async => events.add(Playback.playing);
  @override
  Future<void> start(Recording track) => resume();
  @override
  Future<void> seek(Duration value) async {
    seekTo = value;
  }

  Duration? seekTo;
}

Future<void> settle() async =>
    Future<void>.delayed(const Duration(milliseconds: 15));
void main() {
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
        (id: 1, name: 'test'),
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
      bloc.add(Listen(refs, (name: 'test', id: 1), 0));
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
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      expect(find.text('Surah Demo 2'), findsOneWidget);
      expect(find.text('Juz’ 1'), findsOneWidget);
      expect(find.byType(SurahBanner), findsOneWidget);
      expect(find.byType(ArabicLine), findsNWidgets(13));
      expect(find.byType(VerseMarker), findsNWidgets(13));
      expect(
        find.text(
          leaf(1).words
              .where((w) => w.ref.ayah == 1 && !w.end)
              .map((w) => w.text)
              .join(' '),
        ),
        findsOneWidget,
      );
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
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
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
    await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
    await t.pumpAndSettle();
    expect(find.byType(ReversePage), findsOneWidget);
    expect(find.textContaining('Sample 2/1'), findsOneWidget);
    await t.tapAt(const Offset(330, 221));
    await t.pump(const Duration(milliseconds: 70));
    await t.tapAt(const Offset(330, 221));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(Original), findsOneWidget);
    expect(repo.last.back, isFalse);
    expect(repo.last.page, 2);
  });
  testWidgets(
    'panels hide after 3 seconds, double tap flips, RTL swipe stays on reverse',
    (t) async {
      final repo = Repository();
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
      await t.pumpAndSettle();
      expect(find.byType(Original), findsOneWidget);
      const point = Offset(300, 260);
      await t.tapAt(point);
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(find.byType(ReaderControls), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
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
      await t.tap(find.text('К оригиналу'));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      await t.dragFrom(const Offset(150, 230), const Offset(550, 0));
      await t.pumpAndSettle();
      expect(repo.last.page, 3);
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
      await t.pumpWidget(MyApp(repository: repo, createPlayer: Player.new));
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

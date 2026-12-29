import 'package:al_furqan/Feature/data/reader/listening_store.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/reader_session.dart';
import 'package:al_furqan/Feature/presentation/reader/audio_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'background_audio_test.dart' show ResumePlayer;
import 'widget_test.dart'
    show Memory, Repository, leaf, settle, CompletingPlayer;

void main() {
  const voice = (id: 1, name: 'Test', style: null);
  test('headless automation resumes an ordinary checkpoint and deduplicates requests', () async {
    final repo = Repository()
      ..last = const Position(informed: true, voice: voice);
    final store = LocalListeningStore(Memory());
    final ref = leaf(2).refs[1];
    const offset = Duration(milliseconds: 2500);
    await store.save((
      page: 2,
      voice: 1,
      ref: ref,
      offset: offset,
      interrupted: false,
    ));
    final player = ResumePlayer();
    final session = ReaderSession(repo, player, store: store);
    addTearDown(session.close);
    final first = session.playOnBluetooth(() async => true);
    final second = session.playOnBluetooth(() async => true);
    expect(first, same(second));
    expect(await first, isTrue);
    expect(player.started, offset);
    expect(session.reader.state.position.page, 2);
    expect(session.audio.state.active, ref);
    session.audio.add(PauseResume());
    await settle();
    expect(session.audio.state.status, Playback.paused);
    expect(await session.playOnBluetooth(() async => true), isTrue);
    expect(session.audio.state.active, ref);
  });
  test(
    'no output, no selected voice, or disabled switch never starts audio',
    () async {
      for (final p in [
        const Position(),
        const Position(voice: voice, bluetoothResume: false),
        const Position(voice: voice),
      ]) {
        final player = ResumePlayer();
        final session = ReaderSession(Repository()..last = p, player);
        expect(
          await session.playOnBluetooth(
            () async => p.voice == null || !p.bluetoothResume,
          ),
          isFalse,
        );
        expect(player.started, isNull);
        await session.close();
      }
    },
  );
  test(
    'background action starts selected voice and advances without a view',
    () async {
      final player = CompletingPlayer();
      final repo = Repository()..last = const Position(voice: voice);
      final session = ReaderSession(repo, player);
      addTearDown(session.close);
      expect(await session.playOnBluetooth(() async => true), isTrue);
      for (final ref in leaf(1).refs) {
        expect(session.audio.state.active, ref);
        player.finish();
        await settle();
      }
      expect(session.audio.state.active, leaf(2).refs.first);
    },
  );
}

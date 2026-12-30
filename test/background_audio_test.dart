import 'dart:async';

import 'package:al_furqan/Feature/data/reader/listening_store.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/audio_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/playback_banner.dart';
import 'package:al_furqan/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show Memory, Player, Repository, leaf, settle;

class Buttons implements MediaControls {
  final input = StreamController<TransportCommand>.broadcast();
  @override
  Stream<TransportCommand> get commands => input.stream;
  void send(TransportAction action) => input.add((action: action, seek: null));
  @override
  void update(
    Playback status,
    Recording? track,
    Duration position,
    Duration? duration,
    double speed, {
    required bool previous,
    required bool next,
  }) {}
}

class ResumePlayer extends Player {
  Duration? started;
  @override
  Future<void> start(
    Recording track, {
    Duration offset = Duration.zero,
    Future<bool> Function()? routeCheck,
  }) {
    started = offset;
    return super.start(track, offset: offset, routeCheck: routeCheck);
  }
}

void main() {
  const voice = (id: 1, name: 'Test', style: null);
  test(
    'Bluetooth resumes interrupted playback but respects explicit pause',
    () async {
      final remote = Buttons();
      final audio = QuranAudioBloc(Repository(), Player(), media: remote);
      addTearDown(remote.input.close);
      addTearDown(audio.close);
      final queue = leaf(1).refs;
      audio.add(Listen(queue, voice, 0, page: 1));
      await settle();
      remote.send(TransportAction.connected);
      remote.send(TransportAction.disconnected);
      await settle();
      expect(audio.state.status, Playback.paused);
      remote.send(TransportAction.connected);
      await settle();
      expect(audio.state.status, Playback.playing);
      remote.send(TransportAction.next);
      await settle();
      expect(audio.state.active, queue[1]);
      remote.send(TransportAction.pause);
      await settle();
      remote.send(TransportAction.connected);
      remote.send(TransportAction.disconnected);
      remote.send(TransportAction.connected);
      await settle();
      expect(audio.state.status, Playback.paused);
      remote.send(TransportAction.play);
      await settle();
      expect(audio.state.active, queue[1]);
      remote.send(TransportAction.stop);
      await settle();
      expect(audio.state.status, Playback.idle);
    },
  );
  test('restore same verse and offset only for matching reciter, page and implicit start', () async {
    final store = LocalListeningStore(Memory());
    final queue = leaf(1).refs;
    final first = QuranAudioBloc(Repository(), Player(), store: store);
    first.add(Listen(queue, voice, 2, page: 1));
    await settle();
    const offset = Duration(milliseconds: 3456);
    first
      ..add(Seek(offset))
      ..add(PauseResume());
    await settle();
    await first.close();
    final player = ResumePlayer();
    final second = QuranAudioBloc(Repository(), player, store: store);
    addTearDown(second.close);
    second.add(Listen(queue, voice, 0, page: 1, restore: true));
    await settle();
    expect(second.state.active, queue[2]);
    expect(player.started, offset);
    second.add(Listen(queue, voice, 0, page: 1));
    await settle();
    expect(second.state.active, queue.first);
    expect(player.started, Duration.zero);
    second.add(
      Listen(
        queue,
        (id: 2, name: 'Other', style: null),
        1,
        page: 1,
        restore: true,
      ),
    );
    await settle();
    expect(second.state.active, queue[1]);
  });
  test(
    'interrupted Bluetooth session resumes on a matching page after restart',
    () async {
      final remote = Buttons();
      final store = LocalListeningStore(Memory());
      final queue = leaf(1).refs;
      final audio = QuranAudioBloc(
        Repository(),
        Player(),
        media: remote,
        store: store,
      );
      remote.send(TransportAction.connected);
      audio.add(Listen(queue, voice, 2, page: 1));
      await settle();
      const offset = Duration(seconds: 3);
      audio.add(Seek(offset));
      remote.send(TransportAction.disconnected);
      await settle();
      await audio.close();
      final player = ResumePlayer();
      final restored = QuranAudioBloc(
        Repository(),
        player,
        media: remote,
        store: store,
      );
      restored.add(AudioPageChanged(queue, page: 1, voice: voice));
      await settle();
      expect(restored.state.status, Playback.idle);
      remote.send(TransportAction.connected);
      await settle();
      expect(restored.state.active, queue[2]);
      expect(player.started, offset);
      await restored.close();
      await remote.input.close();
    },
  );
  testWidgets('offline notice at top disappears on reconnect', (t) async {
    SharedPreferences.setMockInitialValues({});
    final offline = StreamController<bool>.broadcast();
    addTearDown(offline.close);
    await t.pumpWidget(
      MyApp(
        repository: Repository(),
        createPlayer: Player.new,
        offline: offline.stream,
        startLocale: const Locale('en'),
      ),
    );
    await t.pumpAndSettle();
    offline.add(true);
    await t.pumpAndSettle();
    expect(find.byType(PlaybackBanner), findsOneWidget);
    expect(t.getCenter(find.text('No internet connection')).dy, lessThan(100));
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    offline.add(false);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
  });
}

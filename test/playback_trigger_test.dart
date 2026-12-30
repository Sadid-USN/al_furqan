import 'dart:async';

import 'package:al_furqan/Feature/data/reader/media_controls.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/audio_bloc.dart';
import 'package:al_furqan/Feature/presentation/reader/reader_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show Repository, CompletingPlayer, settle;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('al_furqan/bluetooth_playback');
  const voice = (id: 1, name: 'Test', style: null);
  Future<bool> send(String method) async {
    final result = Completer<ByteData?>();
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method)),
      result.complete,
    );
    return channel.codec.decodeEnvelope((await result.future)!) as bool;
  }

  tearDown(() => channel.setMethodCallHandler(null));

  test(
    'background preserves idle, playing and paused states with Bluetooth',
    () async {
      var connected = false;
      final media = ReaderMediaControls(routeProbe: () async => connected);
      final player = CompletingPlayer();
      final session = ReaderSession(
        Repository()..last = const Position(voice: voice),
        player,
      );
      addTearDown(session.close);
      media.bindBluetooth(session.playOnBluetooth);
      expect(await send('volumeChanged'), isFalse);
      expect(await send('background'), isFalse);
      expect(player.started, isEmpty);
      connected = true;
      expect(await send('background'), isFalse);
      expect(player.started, isEmpty);
      expect(await send('resume'), isTrue);
      expect(await send('background'), isFalse);
      expect(session.audio.state.status, Playback.playing);
      final verse = session.audio.state.active;
      session.audio.add(PauseResume());
      await settle();
      expect(session.audio.state.status, Playback.paused);
      expect(await send('background'), isFalse);
      expect(session.audio.state.status, Playback.paused);
      expect(await send('volumeChanged'), isTrue);
      await send('volumeChanged');
      expect(session.audio.state.status, Playback.playing);
      expect(session.audio.state.active, verse);
      expect(player.started, hasLength(1));
    },
  );

  for (final event in ['bluetoothConnected', 'volumeChanged']) {
    for (final background in [false, true]) {
      test('$event starts once with background=$background', () async {
        var connected = false;
        final media = ReaderMediaControls(routeProbe: () async => connected);
        final player = CompletingPlayer();
        final session = ReaderSession(
          Repository()..last = const Position(voice: voice),
          player,
        );
        addTearDown(session.close);
        media.bindBluetooth(session.playOnBluetooth);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        if (background) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          addTearDown(
            () => binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            ),
          );
        }
        expect(await send(event), isFalse);
        connected = true;
        expect(player.started, isEmpty);
        expect(await send(event), isTrue);
        await send(event);
        expect(player.started, hasLength(1));
        expect(session.audio.state.status, Playback.playing);
      });
    }
  }

  test('disabled Bluetooth preference blocks all automatic triggers', () async {
    final media = ReaderMediaControls(routeProbe: () async => true);
    final player = CompletingPlayer();
    final session = ReaderSession(
      Repository()..last = const Position(voice: voice, bluetoothResume: false),
      player,
    );
    addTearDown(session.close);
    media.bindBluetooth(session.playOnBluetooth);
    for (final event in [
      'volumeChanged',
      'bluetoothConnected',
      'background',
      'resume',
    ]) {
      expect(await send(event), isFalse);
    }
    expect(player.started, isEmpty);
  });
}

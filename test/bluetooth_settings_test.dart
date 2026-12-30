import 'package:al_furqan/Feature/data/reader/listening_store.dart';
import 'package:al_furqan/Feature/data/reader/storage.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/presentation/reader/audio_bloc.dart';
import 'package:al_furqan/core/reader/haptics.dart';
import 'package:al_furqan/main.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_audio_test.dart' show Buttons;
import 'widget_test.dart' show Memory, Repository, Player, leaf, settle;

void main() {
  const voice = (id: 1, name: 'Test', style: null);
  test('new installs and existing settings default to auto-resume, opt-out persists', () async {
    final db = Memory();
    expect((await db.restore()).bluetoothResume, isTrue);
    await db.write(
      'qf:position',
      '{"page":3,"dark":true,"back":false,"marks":[],"informed":true}',
    );
    final before = await db.restore();
    expect(before.bluetoothResume, isTrue);
    expect(before.page, 3);
    await db.save(before.copyWith(bluetoothResume: false));
    expect(await db.restore(), before.copyWith(bluetoothResume: false));
  });
  test(
    'opt-out cancels pending reconnect and preserves manual playback',
    () async {
      final remote = Buttons();
      final store = LocalListeningStore(Memory());
      final audio = QuranAudioBloc(
        Repository(),
        Player(),
        media: remote,
        store: store,
      );
      addTearDown(remote.input.close);
      addTearDown(audio.close);
      final queue = leaf(1).refs;
      audio.add(Listen(queue, voice, 1, page: 1));
      await settle();
      remote.send(TransportAction.connected);
      remote.send(TransportAction.disconnected);
      await settle();
      expect(audio.state.status, Playback.paused);
      audio.add(BluetoothResumeChanged(false));
      await settle();
      expect((await store.load())?.interrupted, isFalse);
      remote.send(TransportAction.connected);
      await settle();
      expect(audio.state.status, Playback.paused);
      remote.send(TransportAction.play);
      await settle();
      expect(audio.state.active, queue[1]);
      remote.send(TransportAction.disconnected);
      remote.send(TransportAction.connected);
      await settle();
      expect(audio.state.status, Playback.paused);
      audio.add(BluetoothResumeChanged(true));
      remote.send(TransportAction.play);
      await settle();
      remote.send(TransportAction.disconnected);
      remote.send(TransportAction.connected);
      await settle();
      expect(audio.state.status, Playback.playing);
    },
  );

  test(
    'disabled setting prevents automatic restart from a saved interruption',
    () async {
      final remote = Buttons();
      final store = LocalListeningStore(Memory());
      final queue = leaf(1).refs;
      await store.save((
        page: 1,
        ref: queue.first,
        voice: voice.id,
        offset: const Duration(seconds: 3),
        interrupted: true,
      ));
      final audio = QuranAudioBloc(
        Repository(),
        Player(),
        media: remote,
        store: store,
      );
      addTearDown(remote.input.close);
      addTearDown(audio.close);
      audio
        ..add(BluetoothResumeChanged(false))
        ..add(AudioPageChanged(queue, page: 1, voice: voice));
      remote.send(TransportAction.connected);
      await settle();
      expect(audio.state.status, Playback.idle);
    },
  );

  testWidgets(
    'Android uses one native click per enabled action, iOS keeps light impact',
    (t) async {
      const channel = MethodChannel('al_furqan/haptics');
      final messenger = t.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String);
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      try {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        hapticTap(() {})!();
        hapticChoice<int>((_) {})!(2);
        hapticSwitch((_) {})(false);
        expect(hapticTap(null), isNull);
        await t.pump();
        expect(calls, ['click', 'click', 'click']);
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        hapticTap(() {})!();
        hapticSwitch((_) {})(true);
        await t.pump();
        expect(calls, [
          'click',
          'click',
          'click',
          'HapticFeedbackType.lightImpact',
        ]);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
  testWidgets('settings tile toggles the reader preference', (t) async {
    SharedPreferences.setMockInitialValues({});
    final repo = Repository();
    await t.pumpWidget(
      MyApp(
        repository: repo,
        createPlayer: Player.new,
        startLocale: const Locale('en'),
      ),
    );
    await t.pumpAndSettle();
    await t.tapAt(const Offset(110, 260));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    final label = find.text('Auto-resume on Bluetooth');
    await t.ensureVisible(label);
    await t.pumpAndSettle();
    await t.tap(label);
    await t.pumpAndSettle();
    expect(repo.last.bluetoothResume, isFalse);
    await t.tap(label);
    await t.pumpAndSettle();
    expect(repo.last.bluetoothResume, isTrue);
  });
}

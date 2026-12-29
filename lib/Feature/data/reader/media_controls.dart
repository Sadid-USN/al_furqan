import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';

class ReaderMediaControls extends BaseAudioHandler implements MediaControls {
  ReaderMediaControls({this.artwork, this.routeProbe});
  final Future<bool> Function()? routeProbe;
  final Uri? artwork;

  static Future<ReaderMediaControls?> initialize() async {
    if (!Platform.isAndroid && !Platform.isIOS) return null;
    // Resolve once, including for a background launch from Shortcuts.
    final path = Platform.isIOS
        ? await const MethodChannel('al_furqan/storage')
              .invokeMethod<String>('nowPlayingArtwork')
        : null;
    return AudioService.init(
      builder: () =>
          ReaderMediaControls(artwork: path == null ? null : Uri.file(path)),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'app.alfurqan.reader.playback',
        androidNotificationChannelName: 'Al-Furqan',
        androidNotificationIcon: 'drawable/ic_recitation',
        androidStopForegroundOnPause: false,
      ),
    );
  }

  static const _channel = MethodChannel('al_furqan/bluetooth_playback');
  Future<bool> Function(Future<bool> Function())? _start;
  bool? _connected;
  static const _routeWait = Duration(milliseconds: 250);

  // On recent Android versions a background app must be a foreground
  // media service before it requests audio focus. Publish buffering first.
  void prepareBluetooth(Recording track, Duration offset) {
    if (!Platform.isAndroid) return;
    mediaItem.add(_item(track, null));
    playbackState.add(
      PlaybackState(
        processingState: AudioProcessingState.buffering,
        playing: true,
        controls: const [MediaControl.pause, MediaControl.stop],
        updatePosition: offset,
      ),
    );
  }

  MediaItem _item(Recording track, Duration? duration) => MediaItem(
    id: '${track.voice.id}/${track.ref.key}',
    title: 'Al-Furqan · ${track.ref.key}',
    artist: track.voice.name,
    artUri: artwork,
    duration: duration,
  );

  Future<void> configureBluetooth(bool enabled) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('configure', enabled);
    } on MissingPluginException {
      // A broadcast-only engine has no Activity to request permission.
      // The persisted preference is checked again by the reader session.
    }
  }

  void bindBluetooth(Future<bool> Function(Future<bool> Function()) start) {
    _start = start;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'background') return false;
      if (call.method == 'volumeChanged' ||
          call.method == 'bluetoothConnected') {
        if (playbackState.value.playing || !await _routed()) return false;
        return start(_routed);
      }
      if (call.method != 'resume') throw MissingPluginException();
      // The system may deliver an automation before switching the output.
      for (var i = 0; i < 20; i++) {
        if (await _routed()) return start(_routed);
        await Future<void>.delayed(_routeWait);
      }
      return false;
    });
  }

  Future<bool> _routed() async {
    if (routeProbe case final probe?) return probe();
    if (Platform.isAndroid) return _connected == true;
    return (await AVAudioSession().currentRoute).outputs.any(
      (port) => const {
        AVAudioSessionPort.bluetoothA2dp,
        AVAudioSessionPort.bluetoothLe,
        AVAudioSessionPort.carAudio,
      }.contains(port.portType),
    );
  }

  final _buttons = StreamController<TransportCommand>.broadcast();
  StreamSubscription<bool>? _routes;
  @override
  Stream<TransportCommand> get commands {
    _buttons.onListen = () {
      _routes = _outputs().distinct().listen((connected) {
        final arrived = _connected == false && connected;
        _connected = connected;
        _send(
          connected ? TransportAction.connected : TransportAction.disconnected,
        );
        // iOS delivers the connection through PlaybackTriggers, which holds
        // a finite background task until the player reports its result.
        if (Platform.isAndroid && arrived && _start != null) {
          unawaited(_start!(_routed));
        }
      }, onError: _buttons.addError);
    };
    _buttons.onCancel = () => _routes?.cancel();
    return _buttons.stream;
  }

  Stream<bool> _outputs() async* {
    if (Platform.isAndroid) {
      yield* const EventChannel('al_furqan/output')
          .receiveBroadcastStream()
          .cast<bool>();
    } else {
      final session = AVAudioSession();
      yield await _routed();
      // Connecting again may be reported as a configuration change or an
      // output override. Only a real change of route passes distinct().
      yield* session.routeChangeStream.asyncMap((_) => _routed());
    }
  }

  void _send(TransportAction action) =>
      _buttons.add((action: action, seek: null));
  @override
  Future<void> play() async => _send(TransportAction.play);
  @override
  Future<void> pause() async => _send(TransportAction.pause);
  @override
  Future<void> seek(Duration position) async =>
      _buttons.add((action: TransportAction.play, seek: position));
  @override
  Future<void> skipToNext() async => _send(TransportAction.next);
  @override
  Future<void> skipToPrevious() async => _send(TransportAction.previous);
  @override
  Future<void> stop() async {
    _send(TransportAction.stop);
    await super.stop();
  }

  @override
  void update(
    Playback status,
    Recording? track,
    Duration position,
    Duration? duration,
    double speed, {
    required bool previous,
    required bool next,
  }) {
    final playing = status == Playback.playing;
    if (track != null) {
      final item = _item(track, duration);
      if (mediaItem.value?.id != item.id ||
          mediaItem.value?.duration != duration) {
        mediaItem.add(item);
      }
    }
    if (mediaItem.value == null) return;
    final processing = switch (status) {
      Playback.playing || Playback.paused => AudioProcessingState.ready,
      Playback.loading => AudioProcessingState.buffering,
      _ => AudioProcessingState.idle,
    };
    playbackState.add(
      PlaybackState(
        processingState: processing,
        playing:
            playing ||
            status == Playback.loading && playbackState.value.playing,
        controls: [
          if (previous) MediaControl.skipToPrevious,
          playing || status == Playback.loading
              ? MediaControl.pause
              : MediaControl.play,
          if (next) MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {MediaAction.seek},
        updatePosition: position,
        speed: speed,
      ),
    );
    if (processing == AudioProcessingState.idle) mediaItem.add(null);
  }
}

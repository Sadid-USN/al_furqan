import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
part 'audio_bloc.freezed.dart';

sealed class AudioEvent {}

final class Listen extends AudioEvent {
  Listen(
    this.queue,
    this.voice,
    this.index, {
    this.page,
    this.restore = false,
    this.routeCheck,
  });
  final bool restore;
  final Future<bool> Function()? routeCheck;
  // A standalone recording has no page to advance from.
  final int? page;
  final List<Verse> queue;
  final Voice voice;
  final int index;
}

// Sent on navigation and when a previously missing page becomes available.
final class AudioPageChanged extends AudioEvent {
  AudioPageChanged(this.refs, {this.page, this.error, this.voice});
  final Voice? voice;
  final int? page;
  final List<Verse>? refs;
  final Failure? error;
}

final class _Resolved extends AudioEvent {
  _Resolved(this.source, this.track, this.error);
  final int source;
  final Recording? track;
  final Failure? error;
}

final class PreviewVoice extends AudioEvent {
  PreviewVoice(this.voice, this.ref);
  final Voice voice;
  final Verse ref;
}

final class StopPreview extends AudioEvent {}

final class BluetoothResumeChanged extends AudioEvent {
  BluetoothResumeChanged(this.enabled);
  final bool enabled;
}

final class _Remote extends AudioEvent {
  _Remote(this.command);
  final TransportCommand command;
}

final class BluetoothStartFailed extends AudioEvent {
  BluetoothStartFailed(this.failure);
  final Failure failure;
}

final class ResumeBluetooth extends AudioEvent {
  ResumeBluetooth(this.routed);
  final Future<bool> Function() routed;
}

final class PauseResume extends AudioEvent {}

final class PauseForVoice extends AudioEvent {}

final class Seek extends AudioEvent {
  Seek(this.to);
  final Duration to;
}

final class Speed extends AudioEvent {
  Speed(this.value);
  final double value;
}

final class Repeat extends AudioEvent {}

final class _Word extends AudioEvent {
  _Word(this.track, this.position);
  final Recording track;
  final int? position;
}

final class _Status extends AudioEvent {
  _Status(this.source, this.value);
  final int source;
  final Playback value;
}

@freezed
abstract class AudioState with _$AudioState {
  const AudioState._();
  const factory AudioState({
    @Default([]) List<Verse> queue,
    int? preview,
    @Default(0) int index,
    int? page,
    Verse? continuationAfter,
    @Default(false) bool repeat,
    @Default(1.0) double speed,
    @Default(Playback.idle) Playback status,
    int? word,
    Recording? recording,
    Failure? error,
  }) = _AudioState;
  int? get nextPage {
    final current = page;
    if (current == null ||
        current >= Mushaf.last ||
        repeat ||
        status != Playback.ended ||
        index != queue.length - 1) {
      return null;
    }
    return current + 1;
  }

  Verse? get active => status == Playback.playing || status == Playback.paused
      ? recording?.ref
      : null;
}

class QuranAudioBloc extends Bloc<AudioEvent, AudioState> {
  QuranAudioBloc(this.repo, this.player, {this.media, this.store})
    : super(const AudioState()) {
    on<AudioEvent>(
      _handle,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );

    _remote = media?.commands.listen((command) {
      if (command.action == TransportAction.connected) _outputAvailable = true;
      if (command.action == TransportAction.disconnected) {
        _outputAvailable = false;
      }
      if (!isClosed) add(_Remote(command));
    }, onError: (Object error, StackTrace stack) => addError(error, stack));
    _subscription = player.status.listen((value) {
      if (!isClosed && _acceptStatus) add(_Status(_source, value));
    });
  }
  final MediaControls? media;
  final ListeningStore? store;
  StreamSubscription<TransportCommand>? _remote;
  StreamSubscription<Duration>? _clock;
  Future<bool> Function()? _routeCheck;
  Duration _position = Duration.zero;
  Duration _savedAt = Duration.zero;
  static const _interval = Duration(seconds: 2);
  bool _resumeOnConnect = false;
  bool _manualPause = false;
  bool _connected = false;
  bool _outputAvailable = false;
  Future<bool> _stillConnected() async => _outputAvailable && _bluetoothResume;
  bool _bluetoothResume = true;
  bool _allowRestore = true;
  AudioPageChanged? _visible;
  Future<void> _restoreOnConnect(Emitter<AudioState> emit) async {
    final page = _visible;
    final voice = page?.voice;
    final refs = page?.refs;
    if (!_bluetoothResume ||
        !_allowRestore ||
        !_connected ||
        refs == null ||
        voice == null ||
        state.status != Playback.idle) {
      return;
    }
    _allowRestore = false;
    ListeningPoint? saved;
    try {
      saved = await store?.load();
    } on Failure catch (e, st) {
      addError(e, st);
      return;
    }
    if (saved == null ||
        !saved.interrupted ||
        saved.page != page?.page ||
        saved.voice != voice.id) {
      return;
    }
    final index = refs.indexOf(saved.ref);
    if (index >= 0 && !emit.isDone) {
      await _replace(
        emit,
        refs,
        voice,
        index,
        page: page!.page,
        offset: saved.offset,
        routeCheck: _stillConnected,
      );
    }
  }

  Future<void> _writes = Future.value();

  void _save({bool clear = false}) {
    final target = store;
    final track = state.recording;
    final page = state.page;
    if (target == null ||
        track == null ||
        page == null ||
        state.preview != null) {
      return;
    }
    _savedAt = _position;
    final point = clear
        ? null
        : (
            page: page,
            voice: track.voice.id,
            ref: track.ref,
            offset: _position,
            interrupted: _resumeOnConnect,
          );
    _writes = _writes.then((_) => target.save(point)).catchError((
      Object e,
      StackTrace st,
    ) {
      if (!isClosed) addError(e, st);
    });
  }

  void _publish(AudioState s) {
    final continuing =
        s.status == Playback.ended &&
        (s.nextPage != null || s.index + 1 < s.queue.length);
    media?.update(
      continuing ? Playback.loading : s.status,
      s.recording,
      _position,
      player.duration,
      s.speed,
      previous: s.index > 0,
      next: s.index + 1 < s.queue.length,
    );
  }

  @override
  void onChange(Change<AudioState> change) {
    super.onChange(change);
    final a = change.currentState, b = change.nextState;
    if (a.status != b.status ||
        a.speed != b.speed ||
        a.recording != b.recording) {
      _publish(b);
    }
  }

  final ReaderRepository repo;
  final Recitation player;
  late final StreamSubscription<Playback> _subscription;
  bool _acceptStatus = false;
  int _source = 0;
  Voice? _voice;
  bool _playingObserved = false;

  Future<void> _replace(
    Emitter<AudioState> emit,
    List<Verse> queue,
    Voice? voice,
    int index, {
    required int? page,
    Verse? continuationAfter,
    Failure? error,
    Duration offset = Duration.zero,
    Future<bool> Function()? routeCheck,
  }) async {
    // Invalidate queued callbacks before pausing the previous file.
    final source = ++_source;
    _allowRestore = false;
    _manualPause = false;
    _resumeOnConnect = false;
    _routeCheck = routeCheck;
    _position = _savedAt = offset;
    _acceptStatus = false;
    _playingObserved = false;
    _voice = voice;
    emit(
      state.copyWith(
        queue: queue,
        page: page,
        continuationAfter: continuationAfter,
        index: index,
        recording: null,
        word: null,
        error: error,
        status: error != null
            ? Playback.failed
            : voice == null
            ? Playback.idle
            : Playback.loading,
      ),
    );
    unawaited(_clock?.cancel());
    _clock = null;
    await player.pause();
    if (voice != null && queue.isNotEmpty && !emit.isDone) {
      // Keep navigation responsive while metadata is in flight.
      unawaited(_resolve(source, queue[index], voice));
    }
  }

  Future<void> _resolve(int source, Verse ref, Voice voice) async {
    try {
      final track = await repo.recording(ref, voice);
      if (!isClosed) add(_Resolved(source, track, null));
    } on Exception catch (e) {
      if (!isClosed) {
        add(_Resolved(source, null, e is Failure ? e : Failure.audio));
      }
    }
  }

  Future<void> _handle(AudioEvent event, Emitter<AudioState> emit) async {
    try {
      switch (event) {
        case PreviewVoice(:final voice, :final ref):
          if (state.repeat) await player.repeat(false);
          emit(state.copyWith(preview: voice.id, repeat: false));
          await _replace(emit, [ref], voice, 0, page: null);
        case StopPreview():
          if (state.preview == null) return;
          await _replace(emit, const [], null, 0, page: null);
          emit(state.copyWith(preview: null));
        case AudioPageChanged(:final refs, :final page, :final error):
          if (state.preview != null) return;
          _visible = event;
          if (state.status == Playback.idle) {
            await _restoreOnConnect(emit);
            return;
          }
          final advancing = page != null && page == state.nextPage;
          final follow =
              advancing ||
              state.status == Playback.playing ||
              state.status == Playback.loading;
          if (!follow || error != null || (refs != null && refs.isEmpty)) {
            await _replace(
              emit,
              const [],
              null,
              0,
              page: null,
              error: follow ? error ?? Failure.unavailable : null,
            );
            return;
          }
          // A file covers the complete verse even if its text spans pages.
          final after = advancing
              ? state.recording?.ref ?? state.continuationAfter
              : page == state.page
              ? state.continuationAfter
              : null;
          if (refs == null) {
            await _replace(
              emit,
              const [],
              _voice,
              0,
              page: page,
              continuationAfter: after,
            );
            return;
          }
          final start = after != null && refs.first == after ? 1 : 0;
          if (start == refs.length) {
            // A page containing only the end of a verse already heard.
            emit(
              state.copyWith(
                page: page,
                queue: refs,
                index: 0,
                status: Playback.ended,
                continuationAfter: after,
              ),
            );
            return;
          }
          await _replace(emit, refs, _voice, start, page: page);
        case Listen(:final queue, :final voice, :final index, :final page):
          if (index < 0 || index >= queue.length) return;
          if (state.preview != null) emit(state.copyWith(preview: null));
          ListeningPoint? saved;
          if (event.restore && page != null && store != null) {
            await _writes;
            try {
              saved = await store!.load();
            } on Failure catch (e, st) {
              addError(e, st);
            }
          }
          final resumeIndex =
              saved != null && saved.page == page && saved.voice == voice.id
              ? queue.indexOf(saved.ref)
              : -1;
          await _replace(
            emit,
            queue,
            voice,
            resumeIndex < 0 ? index : resumeIndex,
            page: page,
            offset: resumeIndex < 0 ? Duration.zero : saved!.offset,
            routeCheck: event.routeCheck,
          );
        case _Resolved(:final source, :final track, :final error):
          if (source != _source) return;
          if (track == null) {
            emit(state.copyWith(status: Playback.failed, error: error));
            return;
          }
          _acceptStatus = true;
          await player.start(track, offset: _position, routeCheck: _routeCheck);
          if (emit.isDone) return;
          emit(state.copyWith(recording: track, word: null));
          int? word;
          _clock = player.position.listen((value) {
            if (isClosed || source != _source || !_acceptStatus) return;
            _position = value;
            if (state.status == Playback.playing &&
                (value - _savedAt).abs() >= _interval) {
              _save();
              _publish(state);
            }
            if (track.times.isEmpty) return;
            final n = highlighted(track, value, player.duration);
            if (n != word) {
              word = n;
              add(_Word(track, n));
            }
          });
        case BluetoothResumeChanged(:final enabled):
          _bluetoothResume = enabled;
          if (!enabled) {
            _allowRestore = false;
            if (_resumeOnConnect) {
              _resumeOnConnect = false;
              _save();
            }
          }
        case _Remote(:final command):
          if (command.seek case final offset?) {
            if (state.recording != null) add(Seek(offset));
            return;
          }
          final playing = state.status == Playback.playing;
          switch (command.action) {
            case TransportAction.disconnected:
              if (!_connected) return;
              _connected = false;
              if (state.status == Playback.loading &&
                  state.recording == null &&
                  state.preview == null) {
                // Invalidate metadata still in flight before it can play on the speaker.
                ++_source;
                _resumeOnConnect = _bluetoothResume;
                emit(state.copyWith(status: Playback.paused));
                return;
              }
              if (state.preview != null ||
                  state.recording == null ||
                  _manualPause) {
                return;
              }
              if (playing ||
                  state.status == Playback.paused ||
                  state.status == Playback.loading) {
                _resumeOnConnect = _bluetoothResume;
                await player.pause();
                _save();
              }
            case TransportAction.connected:
              _connected = true;
              if (!_bluetoothResume) return;
              if (state.status == Playback.idle) {
                await _restoreOnConnect(emit);
                return;
              }
              if (!_resumeOnConnect || _manualPause) return;
              _resumeOnConnect = false;
              if (state.recording == null) {
                await _replace(
                  emit,
                  state.queue,
                  _voice,
                  state.index,
                  page: state.page,
                  offset: _position,
                  routeCheck: _stillConnected,
                );
                return;
              }
              await player.resume();
            case TransportAction.play:
              if (state.status == Playback.paused) {
                _manualPause = _resumeOnConnect = false;
                await player.resume();
              }
            case TransportAction.pause:
            case TransportAction.stop:
              _manualPause = true;
              _resumeOnConnect = false;
              _save();
              if (command.action == TransportAction.stop ||
                  state.recording == null) {
                await _replace(emit, const [], null, 0, page: null);
                emit(state.copyWith(preview: null));
              } else {
                await player.pause();
              }
            case TransportAction.previous:
            case TransportAction.next:
              final target =
                  state.index +
                  (command.action == TransportAction.next ? 1 : -1);
              if (_voice != null &&
                  target >= 0 &&
                  target < state.queue.length) {
                await _replace(
                  emit,
                  state.queue,
                  _voice,
                  target,
                  page: state.page,
                );
              }
          }
        case _Word(:final track, :final position):
          if (state.recording == track) emit(state.copyWith(word: position));
        case PauseForVoice():
          _manualPause = true;
          _resumeOnConnect = false;
          if (state.status == Playback.playing) await player.pause();
        case BluetoothStartFailed(:final failure):
          if (state.status != Playback.playing) {
            emit(state.copyWith(status: Playback.failed, error: failure));
          }
        case ResumeBluetooth(:final routed):
          if (_bluetoothResume &&
              state.status == Playback.paused &&
              state.recording != null &&
              await routed()) {
            _manualPause = _resumeOnConnect = false;
            await player.resume();
          }
        case PauseResume():
          _manualPause = state.status == Playback.playing;
          _resumeOnConnect = false;
          if (state.recording == null) return;
          if (state.status == Playback.playing) {
            await player.pause();
          } else {
            await player.resume();
          }
        case Seek(:final to):
          await player.seek(to);
          _position = to;
          _save();
          _publish(state);
        case Speed(:final value):
          await player.speed(value);
          emit(state.copyWith(speed: value));
        case Repeat():
          await player.repeat(!state.repeat);
          emit(state.copyWith(repeat: !state.repeat));
        case _Status(:final source, :final value):
          if (source != _source || state.recording == null) return;
          if (value == Playback.playing) {
            _playingObserved = true;
            _save();
          }
          if (_playingObserved &&
              (value == Playback.paused || value == Playback.failed)) {
            _save();
          }
          if (value == Playback.ended) _save(clear: true);
          if (!_playingObserved &&
              value != Playback.failed &&
              value != Playback.loading) {
            return;
          }
          if (value == Playback.ended || value == Playback.failed) {
            _playingObserved = false;
          }
          emit(
            state.copyWith(
              status: value,
              error: value == Playback.failed ? Failure.audio : state.error,
            ),
          );
          if (value == Playback.ended &&
              !state.repeat &&
              state.index + 1 < state.queue.length) {
            await _replace(
              emit,
              state.queue,
              state.recording!.voice,
              state.index + 1,
              page: state.page,
            );
          }
      }
    } on Exception catch (e) {
      if (!emit.isDone) {
        emit(
          state.copyWith(
            status: Playback.failed,
            error: e is Failure ? e : Failure.audio,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await _clock?.cancel();
    await _remote?.cancel();
    if (state.status == Playback.playing || state.status == Playback.paused) {
      _save();
    }
    await _writes;
    await _subscription.cancel();
    await super.close();
    await player.dispose();
  }
}

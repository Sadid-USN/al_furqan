import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
part 'audio_bloc.freezed.dart';

sealed class AudioEvent {}

final class Listen extends AudioEvent {
  Listen(this.queue, this.voice, this.index, {this.page});
  // A standalone recording has no page to advance from.
  final int? page;
  final List<Verse> queue;
  final Voice voice;
  final int index;
}

// Sent on navigation and when a previously missing page becomes available.
final class AudioPageChanged extends AudioEvent {
  AudioPageChanged(this.refs, {this.page, this.error});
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

final class PauseResume extends AudioEvent {}

final class Seek extends AudioEvent {
  Seek(this.to);
  final Duration to;
}

final class Speed extends AudioEvent {
  Speed(this.value);
  final double value;
}

final class Repeat extends AudioEvent {}

final class SaveAudio extends AudioEvent {}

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
    @Default(0) int index,
    int? page,
    Verse? continuationAfter,
    @Default(false) bool repeat,
    @Default(1.0) double speed,
    @Default(Playback.idle) Playback status,
    @Default(false) bool saving,
    int? word,
    Recording? saved,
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
  QuranAudioBloc(this.repo, this.player) : super(const AudioState()) {
    on<AudioEvent>(
      _handle,
      transformer: (events, mapper) =>
          events.where((e) => e is! SaveAudio).asyncExpand(mapper),
    );
    on<SaveAudio>(_download);
    _subscription = player.status.listen((value) {
      if (!isClosed && _acceptStatus) add(_Status(_source, value));
    });
  }
  StreamSubscription<int?>? _clock;
  final ReaderRepository repo;
  final Recitation player;
  late final StreamSubscription<Playback> _subscription;
  bool _acceptStatus = false;
  int _source = 0;
  Voice? _voice;
  bool _playingObserved = false;

  Future<void> _download(SaveAudio event, Emitter<AudioState> emit) async {
    final track = state.recording;
    if (track == null || state.saving) return;
    emit(state.copyWith(saving: true, error: null));
    try {
      await player.download(track);
      if (!emit.isDone) emit(state.copyWith(saved: track, saving: false));
    } on Exception catch (e) {
      if (!emit.isDone) {
        emit(
          state.copyWith(
            saving: false,
            error: e is Failure ? e : Failure.storage,
          ),
        );
      }
    }
  }

  Future<void> _replace(
    Emitter<AudioState> emit,
    List<Verse> queue,
    Voice? voice,
    int index, {
    required int? page,
    Verse? continuationAfter,
    Failure? error,
  }) async {
    // Invalidate queued callbacks before pausing the previous file.
    final source = ++_source;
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
    await _clock?.cancel();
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
        case AudioPageChanged(:final refs, :final page, :final error):
          if (state.status == Playback.idle) return;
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
          await _replace(emit, queue, voice, index, page: page);
        case _Resolved(:final source, :final track, :final error):
          if (source != _source) return;
          if (track == null) {
            emit(state.copyWith(status: Playback.failed, error: error));
            return;
          }
          _acceptStatus = true;
          await player.start(track);
          if (emit.isDone) return;
          emit(state.copyWith(recording: track, word: null));
          if (track.times.isNotEmpty) {
            _clock = player.position
                .map(
                  (position) => highlighted(track, position, player.duration),
                )
                .distinct()
                .listen((n) {
                  if (!isClosed) add(_Word(track, n));
                });
          }
        case _Word(:final track, :final position):
          if (state.recording == track) emit(state.copyWith(word: position));
        case PauseResume():
          if (state.recording == null) return;
          if (state.status == Playback.playing) {
            await player.pause();
          } else {
            await player.resume();
          }
        case Seek(:final to):
          await player.seek(to);
        case Speed(:final value):
          await player.speed(value);
          emit(state.copyWith(speed: value));
        case Repeat():
          await player.repeat(!state.repeat);
          emit(state.copyWith(repeat: !state.repeat));
        case _Status(:final source, :final value):
          if (source != _source || state.recording == null) return;
          if (value == Playback.playing) _playingObserved = true;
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
        case SaveAudio():
          return;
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
    await _subscription.cancel();
    await super.close();
    await player.dispose();
  }
}

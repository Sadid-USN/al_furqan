import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
part 'audio_bloc.freezed.dart';

sealed class AudioEvent {}

final class Listen extends AudioEvent {
  Listen(this.queue, this.voice, this.index);
  final List<Verse> queue;
  final Voice voice;
  final int index;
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
  _Status(this.value);
  final Playback value;
}

@freezed
abstract class AudioState with _$AudioState {
  const AudioState._();
  const factory AudioState({
    @Default([]) List<Verse> queue,
    @Default(0) int index,
    @Default(false) bool repeat,
    @Default(1.0) double speed,
    @Default(Playback.idle) Playback status,
    @Default(false) bool saving,
    int? word,
    Recording? saved,
    Recording? recording,
    Failure? error,
  }) = _AudioState;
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
    _subscription = player.status.listen((s) {
      if (!isClosed) add(_Status(s));
    });
  }
  StreamSubscription<int?>? _clock;
  final ReaderRepository repo;
  final Recitation player;
  late final StreamSubscription<Playback> _subscription;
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

  Future<void> _handle(AudioEvent event, Emitter<AudioState> emit) async {
    try {
      switch (event) {
        case Listen(:final queue, :final voice, :final index):
          if (index < 0 || index >= queue.length) return;
          emit(
            state.copyWith(
              queue: queue,
              index: index,
              status: Playback.loading,
              error: null,
              recording: null,
            ),
          );
          await _clock?.cancel();
          await player.pause();
          final track = await repo.recording(queue[index], voice);
          if (emit.isDone) return;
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
        case _Status(:final value):
          if (state.recording == null) return;
          emit(
            state.copyWith(
              status: value,
              error: value == Playback.failed ? Failure.audio : state.error,
            ),
          );
          if (value == Playback.ended &&
              !state.repeat &&
              state.index + 1 < state.queue.length) {
            add(Listen(state.queue, state.recording!.voice, state.index + 1));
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

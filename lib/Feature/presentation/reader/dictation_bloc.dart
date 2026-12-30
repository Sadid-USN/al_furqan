import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/verse_dictation.dart';

sealed class DictationEvent {}

final class ToggleMic extends DictationEvent {}

final class CancelDictation extends DictationEvent {}

final class _Listening extends DictationEvent {
  _Listening(this.id);
  final int id;
}

enum MicPhase { idle, starting, listening, finishing }

class DictationState {
  const DictationState({this.phase = MicPhase.idle, this.words, this.failure});
  final MicPhase phase;
  final String? words;
  final DictationFailure? failure;
  bool get active => phase != MicPhase.idle;
}

class DictationBloc extends Bloc<DictationEvent, DictationState> {
  DictationBloc(this._input) : super(const DictationState()) {
    on<_Listening>((event, emit) {
      if (event.id == _id && state.phase == MicPhase.starting) {
        emit(const DictationState(phase: MicPhase.listening));
      }
    });
    on<CancelDictation>((event, emit) async {
      if (state.active) {
        ++_id;
        await _input.cancel();
      }
      if (!emit.isDone) emit(const DictationState());
    });
    on<ToggleMic>((event, emit) async {
      if (state.active) {
        if (state.phase == MicPhase.starting) {
          add(CancelDictation());
        } else if (state.phase == MicPhase.listening) {
          emit(const DictationState(phase: MicPhase.finishing));
          await _input.finish();
        }
        return;
      }
      final id = ++_id;
      emit(const DictationState(phase: MicPhase.starting));
      try {
        final words = await _input.recognize(
          () {
            if (!isClosed && id == _id) add(_Listening(id));
          },
          (level) {
            if (!isClosed && id == _id && state.phase == MicPhase.listening) {
              _levels.add(level);
            }
          },
        );
        if (emit.isDone || id != _id) return;
        final text = words
            .replaceAll(_punctuation, ' ')
            .replaceAll(_whitespace, ' ')
            .trim();
        emit(
          text.isEmpty
              ? const DictationState(failure: DictationFailure.silence)
              : DictationState(words: text),
        );
      } on DictationFailure catch (failure) {
        if (!emit.isDone && id == _id) emit(DictationState(failure: failure));
      }
    });
  }
  static final _punctuation = RegExp(r'[،؛؟,.!?…:;۔]');
  static final _whitespace = RegExp(r'\s+');
  // Keep high-frequency metering out of search results and diagnostics.
  final _levels = StreamController<double>.broadcast();
  Stream<double> get levels => _levels.stream;
  final VerseDictation _input;
  int _id = 0;
  @override
  Future<void> close() async {
    ++_id;
    if (state.active) await _input.cancel();
    await _levels.close();
    await super.close();
  }
}

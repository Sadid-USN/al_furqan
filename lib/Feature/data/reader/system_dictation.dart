import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../domain/reader/verse_dictation.dart';

/// SpeechToText registers its status and error listeners only once per app.
class SystemDictation implements VerseDictation {
  SystemDictation({SpeechToText? speech}) : _speech = speech ?? SpeechToText();
  final SpeechToText _speech;
  static const silence = Duration(milliseconds: 1600);
  static const _firstWords = Duration(seconds: 8);
  static const _limit = Duration(seconds: 50);
  static const _grace = Duration(milliseconds: 1800);
  _Session? _session;
  bool get active => _session != null;

  void _status(String status) {
    final current = _session;
    // On iOS the native listening notification follows the start cue. A
    // dismissal during that cue can precede the native cancelable state.
    if (current == null || !current.started || current.done) {
      if (status == SpeechToText.listeningStatus) unawaited(_speech.cancel());
      return;
    }
    if (status == SpeechToText.listeningStatus) {
      current.listening();
      current.pause ??= Timer(_firstWords, finish);
    } else if (status == SpeechToText.doneStatus) {
      current.complete();
    } else if (status == SpeechToText.notListeningStatus) {
      current.awaitFinal();
    }
  }

  @override
  Future<String> recognize(
    void Function() listening,
    void Function(double) onLevel,
  ) async {
    if (_session != null) throw DictationFailure.unavailable;
    final current = _Session(listening);
    _session = current;
    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
        onStatus: _status,
        onError: (error) {
          final active = _session;
          if (active == null || !active.started || active.done) return;
          if ([
            'error_no_match',
            'error_speech_timeout',
          ].contains(error.errorMsg)) {
            active.complete();
          } else {
            active.fail(DictationFailure.unavailable);
          }
        },
      );
      if (current.done) throw DictationFailure.cancelled;
      if (!ready) throw DictationFailure.unavailable;
      // Android can omit online-only locales from its installed language list.
      final locales = await _speech.locales().timeout(
        const Duration(seconds: 3),
        onTimeout: () => [],
      );
      final arabic = locales
          .map((l) => l.localeId)
          .where((id) => id.split(RegExp('[-_]')).first == 'ar');
      final locale =
          arabic
              .where((id) => id.replaceAll('_', '-') == 'ar-SA')
              .firstOrNull ??
          arabic.firstOrNull ??
          'ar-SA';
      if (current.done) throw DictationFailure.cancelled;
      current.started = true;
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: locale,
          listenMode: ListenMode.dictation,
          listenFor: _limit,
          partialResults: true,
        ),
        onSoundLevelChange: (raw) {
          if (current.done || current.timer != null || !_speech.isListening) {
            return;
          }
          onLevel(normalizeSpeechLevel(raw, defaultTargetPlatform));
        },
        onResult: (result) {
          if (current.done) return;
          final text = result.recognizedWords.trim();
          if (text.isNotEmpty && text != current.words) {
            current.words = text;
            if (!result.finalResult && current.timer == null) {
              current.pause?.cancel();
              current.pause = Timer(silence, finish);
            }
          }
          if (result.finalResult) current.complete();
        },
      );
      if (!current.done) current.pause ??= Timer(_firstWords, finish);
      final words = await current.result.future.timeout(
        _limit + _grace,
        onTimeout: () => current.words,
      );
      if (current.failure case final error?) throw error;
      if (words.isEmpty) throw DictationFailure.silence;
      return words;
    } on DictationFailure {
      rethrow;
    } on Exception {
      throw DictationFailure.unavailable;
    } finally {
      current.timer?.cancel();
      current.pause?.cancel();
      try {
        if (current.started) await _speech.cancel();
      } on Exception {
        throw DictationFailure.unavailable;
      } finally {
        _session = null;
      }
    }
  }

  @override
  Future<void> finish() async {
    final current = _session;
    if (current == null || current.done) return;
    if (!current.started) return cancel();
    current.awaitFinal();
    try {
      await _speech.stop();
    } on Exception {
      current.fail(DictationFailure.unavailable);
    }
  }

  @override
  Future<void> cancel() async {
    _session?.fail(DictationFailure.cancelled);
  }
}

class _Session {
  _Session(this.listening);
  final void Function() listening;
  final result = Completer<String>();
  String words = '';
  bool started = false;
  DictationFailure? failure;
  Timer? timer, pause;
  bool get done => result.isCompleted;
  void awaitFinal() {
    pause?.cancel();
    timer ??= Timer(SystemDictation._grace, complete);
  }

  void fail(DictationFailure error) {
    if (done) return;
    failure = error;
    complete();
  }

  void complete() {
    if (!done) result.complete(words);
  }
}

/// Apple supplies dBFS, while Android recognizers commonly use RMS dB
/// around zero at rest. Gate quiet noise and limit loud transients.
double normalizeSpeechLevel(double raw, TargetPlatform platform) {
  if (!raw.isFinite) return 0;
  final (floor, peak) = switch (platform) {
    TargetPlatform.iOS || TargetPlatform.macOS => (-54.0, -16.0),
    _ => (1.0, 11.0),
  };
  return ((raw - floor) / (peak - floor)).clamp(0.0, 1.0);
}

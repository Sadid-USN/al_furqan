import 'dart:async';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'audio_bloc.dart';
import 'listening_guard.dart';
import 'reader_bloc.dart';

/// Keeps page transitions and the audio queue in sync even when the OS
/// launches only the audio action and no Flutter view has been attached.
class ReaderSession {
  ReaderSession(
    ReaderRepository repository,
    Recitation player, {
    MediaControls? media,
    ListeningStore? store,
    Future<void> Function(bool)? configureBluetooth,
  }) : reader = QuranReaderBloc(ReadPage(repository)),
       audio = QuranAudioBloc(repository, player, media: media, store: store) {
    var previous = reader.state;
    _reader = reader.stream.listen((s) {
      final before = previous;
      previous = s;
      if (!s.ready) return;
      if (configureBluetooth != null &&
          (!before.ready ||
              before.position.bluetoothResume != s.position.bluetoothResume ||
              before.position.voice != s.position.voice)) {
        unawaited(
          configureBluetooth(
            s.position.bluetoothResume && s.position.voice != null,
          ),
        );
      }
      if (!before.ready ||
          before.position.bluetoothResume != s.position.bluetoothResume) {
        audio.add(BluetoothResumeChanged(s.position.bluetoothResume));
      }
      if (before.position.page != s.position.page ||
          (before.current == null &&
              (s.current != null ||
                  before.errors[before.position.page] !=
                      s.errors[s.position.page]))) {
        audio.add(
          AudioPageChanged(
            s.current?.refs,
            voice: s.position.voice,
            page: s.position.page,
            error: s.errors[s.position.page],
          ),
        );
      }
      if (before.flipping && !s.flipping) _advance();
    });
    _audio = audio.stream.map((s) => s.nextPage).distinct().listen((page) {
      if (page != null) _advance();
    });
    _guard = guard.stream.listen((_) {
      if (!guard.locked) _advance();
    });
    reader.add(OpenReader());
  }

  final QuranReaderBloc reader;
  final QuranAudioBloc audio;
  final guard = ListeningGuard();
  late final StreamSubscription<ReaderState> _reader;
  late final StreamSubscription<int?> _audio;
  late final StreamSubscription<int> _guard;
  Future<bool>? _pending;

  void _advance() {
    final next = audio.state.nextPage;
    if (next != null &&
        next == reader.state.position.page + 1 &&
        !reader.state.flipping &&
        !guard.locked) {
      reader.add(Turn(next));
    }
  }

  Future<bool> playOnBluetooth(Future<bool> Function() routed) =>
      _pending ??= _start(routed).whenComplete(() => _pending = null);

  Future<bool> _start(Future<bool> Function() routed) async {
    const limit = Duration(seconds: 12);
    final deadline = Stopwatch()..start();
    Future<bool> validRoute() async =>
        deadline.elapsed < limit &&
        !reader.isClosed &&
        reader.state.position.bluetoothResume &&
        await routed();
    try {
      if (!reader.state.ready) {
        await reader.stream.firstWhere((s) => s.ready).timeout(limit);
      }
      final prefs = reader.state.position;
      final voice = prefs.voice;
      if (!prefs.bluetoothResume ||
          voice == null ||
          audio.state.preview != null) {
        return false;
      }
      if (!await validRoute()) return false;
      if (audio.state.status == Playback.playing) return true;
      if (audio.state.status == Playback.paused &&
          audio.state.recording != null) {
        if (!reader.state.position.bluetoothResume) return false;
        audio.add(ResumeBluetooth(validRoute));
      } else if (audio.state.status != Playback.loading) {
        final point = await audio.store?.load();
        final page = point?.voice == voice.id ? point!.page : prefs.page;
        if (reader.state.position.page != page) {
          if (reader.state.flipping || guard.locked) return false;
          reader.add(Turn(page));
        }
        bool loaded(ReaderState s) =>
            s.position.page == page &&
            (s.current != null || s.errors[page] != null);
        if (!loaded(reader.state)) {
          await reader.stream.firstWhere(loaded).timeout(limit);
        }
        final refs = reader.state.current?.refs;
        if (refs == null ||
            refs.isEmpty ||
            !await validRoute() ||
            !reader.state.position.bluetoothResume ||
            reader.state.position.voice?.id != voice.id) {
          return false;
        }
        if (audio.state.status == Playback.playing) return true;
        if (audio.state.status != Playback.loading) {
          audio.add(
            Listen(
              refs,
              voice,
              0,
              page: page,
              restore: true,
              routeCheck: validRoute,
            ),
          );
        }
      }
      final result = await audio.stream
          .firstWhere(
            (s) => s.status == Playback.playing || s.status == Playback.failed,
          )
          .timeout(limit);
      return result.status == Playback.playing;
    } on TimeoutException {
      return false;
    } on Failure catch (e) {
      if (!audio.isClosed) audio.add(BluetoothStartFailed(e));
      return false;
    }
  }

  Future<void> close() async {
    await Future.wait<void>([
      _reader.cancel(),
      _audio.cancel(),
      _guard.cancel(),
      guard.close(),
      audio.close(),
      reader.close(),
    ]);
  }
}

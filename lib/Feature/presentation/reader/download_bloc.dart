import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';

sealed class DownloadEvent {}

final class ReadAudio extends DownloadEvent {}

final class SaveSurah extends DownloadEvent {
  SaveSurah(this.voice, this.chapter);
  final Voice voice;
  final Chapter chapter;
  AudioKey get key => (voice: voice.id, surah: chapter.number);
}

final class SaveSelection extends DownloadEvent {
  SaveSelection(this.voice, Iterable<Chapter> chapters, {required this.mobile})
    : chapters = List.unmodifiable(chapters);
  final Voice voice;
  final List<Chapter> chapters;
  final bool mobile;
}

final class DeleteAudio extends DownloadEvent {
  DeleteAudio(this.voice, {this.surah});
  final int voice;
  final int? surah;
}

final class CancelAudio extends DownloadEvent {}

class DownloadState {
  const DownloadState(
    this.copies, {
    this.busy,
    this.completed = 0,
    this.wifiRequired = false,
    this.failure,
    this.queue = const {},
  });
  final Map<AudioKey, AudioCopy> copies;
  final DownloadEvent? busy;
  final int completed;
  final bool wifiRequired;
  final Set<AudioKey> queue;
  final Failure? failure;
}

class DownloadBloc extends Bloc<DownloadEvent, DownloadState> {
  DownloadBloc(this.library, ReaderRepository repo)
    : super(const DownloadState({})) {
    on<DownloadEvent>(_handle);
    if (library != null) {
      if (repo is ReaderUpdates) {
        _updates = (repo as ReaderUpdates).revisions.listen((_) {
          if (!isClosed) add(ReadAudio());
        });
      }
      add(ReadAudio());
    }
  }
  final AudioLibrary? library;
  StreamSubscription<void>? _updates;
  bool _cancelled = false;
  Future<void> _handle(DownloadEvent event, Emitter<DownloadState> emit) async {
    final store = library;
    if (store == null) return;
    if (event is CancelAudio) {
      _cancelled = true;
      store.cancel();
      return;
    }
    if (state.busy != null) return;
    _cancelled = false;
    final copies = Map.of(state.copies);
    final jobs = [
      if (event is SaveSurah) event,
      if (event is SaveSelection)
        for (final chapter in event.chapters)
          if (copies[(voice: event.voice.id, surah: chapter.number)]?.count !=
              chapter.count)
            SaveSurah(event.voice, chapter),
    ];
    emit(DownloadState(state.copies, busy: event));
    StreamSubscription<bool>? network;
    Failure? error;
    var wifiRequired = false;
    try {
      if (event is SaveSelection && !event.mobile && store is AudioStorage) {
        final monitor = store as AudioStorage;
        void stop() {
          wifiRequired = true;
          error = Failure.offline;
          _cancelled = true;
          store.cancel();
        }

        network = monitor.wifiChanges.listen((wifi) {
          if (!wifi) stop();
        }, onError: (Object _) => stop());
        if (!await monitor.wifi()) stop();
      }
      for (var i = 0; i < jobs.length; i++) {
        if (_cancelled || emit.isDone || isClosed) break;
        final job = jobs[i];
        final queue = Set<AudioKey>.unmodifiable(
          jobs.skip(i).map((j) => j.key),
        );
        final saved = Map<AudioKey, AudioCopy>.unmodifiable(copies);
        void progress(int n) {
          if (!emit.isDone) {
            emit(DownloadState(saved, busy: job, completed: n, queue: queue));
          }
        }

        progress(0);
        await store.download(job.voice, job.chapter, progress);
        copies[job.key] = (voice: job.voice, count: job.chapter.count);
      }
      if (event is DeleteAudio) {
        await store.remove(event.voice, surah: event.surah);
      }
    } on Failure catch (e) {
      if (e != Failure.cancelled) error ??= e;
    } finally {
      await network?.cancel();
    }
    if (emit.isDone || isClosed) return;
    try {
      final saved = await store.inventory();
      if (!_cancelled &&
          jobs.any((j) => saved[j.key]?.count != j.chapter.count)) {
        error ??= Failure.unavailable;
      }
      if (!emit.isDone) {
        emit(
          DownloadState(
            Map.unmodifiable(saved),
            wifiRequired: wifiRequired,
            failure: error,
          ),
        );
      }
    } on Failure catch (e) {
      if (!emit.isDone) {
        emit(
          DownloadState(
            Map.unmodifiable(copies),
            wifiRequired: wifiRequired,
            failure: error ?? e,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await _updates?.cancel();
    library?.close();
    await super.close();
  }
}

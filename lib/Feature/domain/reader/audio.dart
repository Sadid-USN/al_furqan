import 'reader.dart';

enum Playback { idle, loading, playing, paused, ended, failed }

abstract interface class Recitation {
  Stream<Playback> get status;
  Stream<Duration> get position;
  Duration? get duration;
  Future<void> start(
    Recording track, {
    Duration offset = Duration.zero,
    Future<bool> Function()? routeCheck,
  });
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration value);
  Future<void> speed(double value);
  Future<void> repeat(bool value);
  Future<void> dispose();
}

typedef AudioKey = ({int voice, int surah});
typedef AudioCopy = ({Voice voice, int count});

abstract interface class AudioLibrary {
  Future<Map<AudioKey, AudioCopy>> inventory();
  Future<void> download(
    Voice voice,
    Chapter chapter,
    void Function(int) progress,
  );
  void cancel();
  Future<void> remove(int voice, {int? surah});
  void close();
}

typedef AudioSpace = ({int free, int total, Map<AudioKey, int> sizes});

abstract interface class AudioStorage {
  Future<AudioSpace> space();
  Future<bool> wifi();
  Stream<bool> get wifiChanges;
}

typedef ListeningPoint = ({
  int page,
  int voice,
  Verse ref,
  Duration offset,
  bool interrupted,
});

abstract interface class ListeningStore {
  Future<ListeningPoint?> load();
  Future<void> save(ListeningPoint? point);
}

enum TransportAction {
  play,
  pause,
  stop,
  previous,
  next,
  connected,
  disconnected,
}

typedef TransportCommand = ({TransportAction action, Duration? seek});

abstract interface class MediaControls {
  Stream<TransportCommand> get commands;
  void update(
    Playback status,
    Recording? track,
    Duration position,
    Duration? duration,
    double speed, {
    required bool previous,
    required bool next,
  });
}

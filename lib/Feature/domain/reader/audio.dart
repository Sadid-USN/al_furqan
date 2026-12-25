import 'reader.dart';

enum Playback { idle, loading, playing, paused, ended, failed }

abstract interface class Recitation {
  Stream<Playback> get status;
  Stream<Duration> get position;
  Duration? get duration;
  Future<void> start(Recording track);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration value);
  Future<void> speed(double value);
  Future<void> repeat(bool value);
  Future<void> download(Recording track);
  Future<void> dispose();
}

enum DictationFailure implements Exception { unavailable, silence, cancelled }

abstract interface class VerseDictation {
  /// Levels are normalized to 0..1 and contain no audio samples.
  Future<String> recognize(
    void Function() listening,
    void Function(double) onLevel,
  );
  Future<void> finish();
  Future<void> cancel();
}

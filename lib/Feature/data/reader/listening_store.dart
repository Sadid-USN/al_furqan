import 'dart:convert';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'storage.dart';

class LocalListeningStore implements ListeningStore {
  const LocalListeningStore(this.store);
  final ReaderStore store;
  static const _key = 'reader.listeningPoint';

  @override
  Future<ListeningPoint?> load() async {
    final raw = await store.read(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      if (jsonDecode(raw)
          case [
            int page,
            int voice,
            int surah,
            int ayah,
            int ms,
            bool interrupted,
          ]
          when Mushaf.valid(page) &&
              voice > 0 &&
              surah > 0 &&
              ayah > 0 &&
              ms >= 0) {
        return (
          page: page,
          voice: voice,
          ref: (surah: surah, ayah: ayah),
          offset: Duration(milliseconds: ms),
          interrupted: interrupted,
        );
      }
      throw Failure.invalid;
    } on FormatException {
      throw Failure.invalid;
    }
  }

  @override
  Future<void> save(ListeningPoint? point) => store.write(
    _key,
    point == null
        ? ''
        : jsonEncode([
            point.page,
            point.voice,
            point.ref.surah,
            point.ref.ayah,
            point.offset.inMilliseconds,
            point.interrupted,
          ]),
  );
}

import 'package:freezed_annotation/freezed_annotation.dart';
part 'reader.freezed.dart';

abstract final class Mushaf {
  static const id = 4, kfgqpc = 5;
  static const defaultId = kfgqpc;
  static const supported = [defaultId, id];
  static const first = 1, last = 604, surahs = 114, lines = 15;
  static bool valid(int n) => n >= first && n <= last;
}

enum Failure implements Exception {
  configuration,
  access,
  offline,
  localUsb,
  localNetwork,
  secureConnection,
  invalid,
  unavailable,
  busy,
  server,
  storage,
  audio,
  cancelled;

  bool get isConnectionError => switch (this) {
    offline || localUsb || localNetwork || secureConnection => true,
    _ => false,
  };
}

typedef Verse = ({int surah, int ayah});

extension Reference on Verse {
  String get key => '$surah:$ayah';
  bool precedes(Verse other) =>
      surah < other.surah || surah == other.surah && ayah < other.ayah;
}

typedef Word = ({Verse ref, String text, int line, int position, bool end});

enum RevelationPlace { makkah, madinah }

typedef Chapter = ({
  RevelationPlace? place,
  int number,
  String name,
  String english,
  String transliteration,
  bool bismillahPre,
  String meaning,
  int count,
  int start,
  int last,
});
typedef Edition = ({String id, String name, String language, bool tafsir});
typedef Voice = ({int id, String name, String? style});
typedef Entry = ({Verse ref, String text, bool continues});
typedef WordTime = ({int position, int start, int end});
typedef Recording = ({
  int id,
  Verse ref,
  Voice voice,
  Uri url,
  List<WordTime> times,
});

int? highlighted(Recording track, Duration position, Duration? duration) {
  final times = track.times;
  if (times.isEmpty ||
      duration == null ||
      times.last.end > duration.inMilliseconds) {
    return null;
  }
  final ms = position.inMilliseconds;
  for (final time in times.reversed) {
    if (ms >= time.start) return time.position;
  }
  return 0;
}

@freezed
abstract class Leaf with _$Leaf {
  const Leaf._();
  const factory Leaf(
    int number,
    List<Word> words, {
    @Default(Mushaf.id) int mushaf,
    @Default([]) List<int> juz,
    @Default([]) List<int> hizb,
    @Default({}) Map<int, int> titles,
    @Default({}) Set<int> centeredLines,
    @Default({}) Map<int, String> openings,
  }) = _Leaf;
  List<Verse> get refs =>
      words.map((w) => w.ref).toSet().toList(growable: false);
  bool partial(Verse ref) =>
      words.first.ref == ref && words.first.position > 1 ||
      words.last.ref == ref && !words.last.end;
}

@freezed
abstract class Position with _$Position {
  const factory Position({
    @Default(Mushaf.first) int page,
    @Default(false) bool back,
    @Default(false) bool dark,
    @Default(false) bool informed,
    @Default(<int>{}) Set<int> marks,
    Edition? edition,
    Voice? voice,
  }) = _Position;
}

enum PreparationStep {
  downloadText,
  checkText,
  saveText,
  downloadLayout,
  checkLayout,
  saveLayout,
}

typedef Preparation = ({PreparationStep step, int bytes, double? fraction});

abstract interface class ReaderPreparation {
  Stream<Preparation?> get preparation;
}

abstract interface class ReaderUpdates {
  Stream<void> get revisions;
}

typedef ListeningVerse = ({String arabic, String translation, String edition});

abstract interface class ReaderRepository {
  int get selectedMushaf;
  Future<void> selectMushaf(int id, int page);
  Future<int> cacheBytes({bool clear = false});
  Future<List<Edition>> downloadedEditions(bool tafsir);
  Future<ListeningVerse> listeningVerse(String locale);
  Future<Position> restore();
  Future<void> save(Position position);
  Future<Leaf> page(int number);
  Future<List<Chapter>> chapters();
  Future<List<Edition>> editions(bool tafsir);
  Future<List<Voice>> voices(Verse ref);
  Future<Map<Verse, String>> notes(int chapter, Edition edition);
  Future<Recording> recording(Verse ref, Voice voice);
  void cancelPagesExcept(int number);
  Future<void> close();
}

class ReadPage {
  const ReadPage(this.repository);
  final ReaderRepository repository;

  Future<List<Entry>> reverse(Leaf leaf, Edition edition) async {
    final notes = <Verse, String>{};
    for (final chapter in leaf.refs.map((v) => v.surah).toSet()) {
      notes.addAll(await repository.notes(chapter, edition));
    }
    return List.unmodifiable(
      leaf.refs.map(
        (ref) => (
          ref: ref,
          text: notes[ref] ?? (throw Failure.unavailable),
          continues: leaf.partial(ref),
        ),
      ),
    );
  }
}

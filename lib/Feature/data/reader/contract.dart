import '../../domain/reader/reader.dart';

import 'edition_text.dart';
import 'tajweed.dart';

typedef Json = Map<String, dynamic>;

String requiredText(Object? value) {
  if (value is! String || value.trim().isEmpty) throw Failure.invalid;
  return value;
}

Json envelope(Object? input) {
  if (input is! Json || input['data'] is! Json) {
    throw Failure.invalid;
  }
  if (input['warnings'] != null &&
      (input['warnings'] is! List || (input['warnings'] as List).isNotEmpty)) {
    throw Failure.unavailable;
  }
  return input['data'] as Json;
}

T checked<T>(T Function() read) {
  try {
    return read();
  } on TypeError {
    throw Failure.invalid;
  } on FormatException {
    throw Failure.invalid;
  } on RangeError {
    throw Failure.invalid;
  } on StateError {
    throw Failure.invalid;
  }
}

Leaf decodePage(Json data, int number, {int mushaf = Mushaf.id}) => checked(() {
  final items = data['words'] as List;
  if (!Mushaf.valid(number) ||
      data['page'] != number ||
      !Mushaf.supported.contains(mushaf) ||
      data['mushaf'] != mushaf ||
      items.isEmpty ||
      data['total_words'] != items.length) {
    throw Failure.invalid;
  }
  final words = <Word>[];
  final colors = <Word, List<TajweedRun>>{};
  var complete = true;
  for (final item in items.cast<Json>()) {
    final ref = reference(item['verse_key']);
    final line = item['line_number'] as int;
    final position = item['position'] as int;
    final kind = item['char_type_name'];
    if (ref.surah < 1 ||
        ref.surah > Mushaf.surahs ||
        ref.ayah < 1 ||
        ref.key != item['verse_key'] ||
        position < 1 ||
        line < 1 ||
        line > Mushaf.lines ||
        (kind != 'word' && kind != 'end')) {
      throw Failure.invalid;
    }
    final prev = words.lastOrNull;
    if (prev != null) {
      final nextVerse = prev.ref.surah == ref.surah
          ? ref.ayah == prev.ref.ayah + 1
          : ref.surah == prev.ref.surah + 1 && ref.ayah == 1;
      if (line < prev.line ||
          (prev.end
              ? !nextVerse || position != 1
              : prev.ref != ref || position != prev.position + 1)) {
        throw Failure.invalid;
      }
    }
    words.add((
      ref: ref,
      text: requiredText(item['text_uthmani']),
      line: line,
      position: position,
      end: kind == 'end',
    ));
    if (complete && kind == 'word') {
      final runs = parseTajweed(item['text_uthmani_tajweed']);
      if (runs == null) {
        complete = false;
      } else {
        colors[words.last] = runs;
      }
    }
  }
  final titles = <int, int>{};
  final openings = <int, String>{};
  final centeredLines = <int>{};
  for (final row in (data['lines'] as List).cast<Json>()) {
    final line = row['line_number'] as int;
    if (row['line_type'] == 'center') {
      if (words.any((word) => word.line == line)) centeredLines.add(line);
      continue;
    }
    if (line < 1 ||
        line > Mushaf.lines ||
        words.any((w) => w.line == line) ||
        titles.containsKey(line) ||
        openings.containsKey(line)) {
      throw Failure.invalid;
    }
    if (row['line_type'] == 'surah_name') {
      final n = row['surah_number'] as int;
      // A heading can occupy the final line before the first ayah on the next page.
      final trailing =
          number < Mushaf.last &&
          line == Mushaf.lines &&
          words.last.line == line - 1 &&
          words.last.end &&
          n == words.last.ref.surah + 1 &&
          n <= Mushaf.surahs;
      final first = words.where((w) => w.line > line).firstOrNull;
      if (titles.containsValue(n) ||
          (!trailing &&
              (first == null ||
                  first.ref.surah != n ||
                  first.ref.ayah != 1 ||
                  first.position != 1))) {
        throw Failure.invalid;
      }
      titles[line] = n;
    } else if (row['line_type'] == 'bismillah' && line < words.last.line) {
      openings[line] = requiredText(row['text']);
    } else {
      throw Failure.invalid;
    }
  }
  List<int> divisions(String key, int max) {
    final values = (data[key] as List).cast<int>().toList();
    if (values.any((v) => v < 1 || v > max)) throw Failure.invalid;
    return values;
  }

  return Leaf(
    number,
    words,
    mushaf: mushaf,
    tajweed: complete ? Map.unmodifiable(colors) : const {},
    juz: divisions('juz', 30),
    hizb: divisions('hizb', Mushaf.hizbs),
    rubElHizb: data.containsKey('rub_el_hizb')
        ? divisions('rub_el_hizb', Mushaf.quarters)
        : const [],
    titles: titles,
    centeredLines: centeredLines,
    openings: openings,
  );
});

List<Chapter> decodeChapters(Json data) => checked(() {
  final list = data['chapters'] as List;
  if (list.length != Mushaf.surahs) {
    throw Failure.invalid;
  }
  return List<Chapter>.generate(list.length, (i) {
    final s = list[i] as Json;
    final pages = s['pages'] as List;
    if (s['id'] != i + 1 ||
        pages.length != 2 ||
        !Mushaf.valid(pages.first as int) ||
        !Mushaf.valid(pages.last as int) ||
        (pages.first as int) > (pages.last as int) ||
        (s['verses_count'] as int) < 1) {
      throw Failure.invalid;
    }
    return (
      number: i + 1,
      place: switch (s['revelation_place']) {
        'makkah' => RevelationPlace.makkah,
        'madinah' => RevelationPlace.madinah,
        _ => null,
      },
      name: requiredText(s['name_arabic']),
      english: requiredText(s['name_simple']),
      transliteration: requiredText(s['name_complex'] ?? s['name_simple']),
      bismillahPre: s['bismillah_pre'] == true,
      meaning: (s['translated_name']?['name'] as String?) ?? '',
      count: s['verses_count'] as int,
      start: pages.first as int,
      last: pages.last as int,
    );
  }, growable: false);
});

Verse reference(Object? raw) {
  final parts = requiredText(raw).split(':');
  if (parts.length != 2) throw Failure.invalid;
  final v = (surah: int.parse(parts.first), ayah: int.parse(parts.last));
  if (v.surah < 1 || v.surah > Mushaf.surahs || v.ayah < 1 || v.key != raw) {
    throw Failure.invalid;
  }
  return v;
}

int identifier(Object? id) {
  if (id is! int || id < 1) throw Failure.invalid;
  return id;
}

List<Edition> decodeEditions(Json data, bool tafsir) => checked(() {
  final key = tafsir ? 'tafsirs' : 'translations';
  return (data[key] as List)
      .cast<Json>()
      .map(
        (r) => (
          id: identifier(r['id']).toString(),
          tafsir: tafsir,
          name: {
            requiredText(r['name']),
            if (r['author_name'] != null) requiredText(r['author_name']),
          }.join(' · '),
          language: requiredText(r['language_name']),
        ),
      )
      .toList();
});
Map<int, String> decodeVoiceNames(Json data) => checked(() {
  final names = <int, String>{};
  for (final row in (data['recitations'] as List).whereType<Json>()) {
    final translated = row['translated_name'];
    if (row['id'] case int id when id > 0) {
      if (translated is Json && translated['name'] is String) {
        final name = (translated['name'] as String).trim();
        if (name.isNotEmpty) names[id] = name;
      }
    }
  }
  return names;
});

List<Voice> decodeVoices(Json data) => checked(
  () => (data['recitations'] as List)
      .cast<Json>()
      .map(
        (r) => (
          id: identifier(r['id']),
          name: requiredText(r['reciter_name']),
          style: switch (r['style']) {
            String value when value.trim().isNotEmpty => value.trim(),
            _ => null,
          },
        ),
      )
      .toList(),
);

Map<Verse, String> decodeNotes(
  Json data,
  Chapter chapter,
  Edition edition, {
  Iterable<Json> parents = const [],
}) => checked(() {
  if (data['group'] != (edition.tafsir ? 'tafsirs' : 'translations') ||
      data['id'].toString() != edition.id) {
    throw Failure.unavailable;
  }
  final result = <Verse, String>{};
  final rows = (data['rows'] as List).cast<Json>();
  final byId = {
    for (final parent in parents) identifier(parent['id']): parent,
    for (final row in rows)
      if (row['id'] != null) row['id']: row,
  };
  for (final row in rows) {
    final ref = reference(row['verse_key']);
    if (ref.surah != chapter.number ||
        ref.ayah > chapter.count ||
        result.containsKey(ref) ||
        row['resource_id'] != null && row['resource_id'] != data['id']) {
      throw Failure.invalid;
    }
    var source = row;
    if (edition.tafsir && (row['text'] == null || row['text'] == '')) {
      final parent = byId[identifier(row['group_tafsir_id'])];
      if (parent == null ||
          parent['resource_id'] != row['resource_id'] ||
          parent['verse_key'] != row['group_verse_key_from'] ||
          parent['group_verse_key_from'] != row['group_verse_key_from'] ||
          parent['group_verse_key_to'] != row['group_verse_key_to']) {
        throw Failure.invalid;
      }
      source = parent;
    }
    final text = requiredText(editionText(requiredText(source['text'])));
    if (edition.tafsir && row['group_verse_key_from'] != null) {
      final start = reference(row['group_verse_key_from']),
          end = reference(row['group_verse_key_to']);
      if (ref.precedes(start) || end.precedes(ref)) throw Failure.invalid;
      result[ref] = '${start.key}–${end.key}\n$text';
    } else {
      result[ref] = text;
    }
  }
  if (result.isEmpty) throw Failure.unavailable;
  return result;
});

Recording decodeRecording(Json row, Verse ref, Voice voice) => checked(() {
  if (row['recitation_id'] != voice.id || row['verse_key'] != ref.key) {
    throw Failure.unavailable;
  }
  identifier(row['id']);
  final url = Uri.https('verses.quran.foundation')
      .resolve(requiredText(row['url']));
  if (url.scheme != 'https' ||
      url.port != 443 ||
      url.userInfo.isNotEmpty ||
      url.hasFragment ||
      !{
        'verses.quran.foundation',
        'mirrors.quranicaudio.com',
      }.contains(url.host)) {
    throw Failure.invalid;
  }
  return (
    id: identifier(row['id']),
    ref: ref,
    voice: voice,
    url: url,
    times: ayahTimes(row['segments'], row['word_count']),
  );
});

// Ayah segments alone use zero-based half-open word ranges. Only accept
// complete, unambiguous one-word spans matched against canonical word counts.
List<WordTime> ayahTimes(Object? segments, Object? count) {
  if (segments is! List ||
      count is! int ||
      count <= 0 ||
      segments.length != count) {
    return const [];
  }
  final times = <WordTime>[];
  for (final span in segments) {
    if (span is! List || span.length != 4 || span.any((x) => x is! int)) {
      return const [];
    }
    final [from, to, start, end] = span.cast<int>();
    if (from != times.length ||
        to != from + 1 ||
        start < (times.lastOrNull?.end ?? 0) ||
        end <= start) {
      return const [];
    }
    times.add((position: to, start: start, end: end));
  }
  return List.unmodifiable(times);
}

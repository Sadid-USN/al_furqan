import 'package:al_furqan/Feature/data/reader/contract.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';

// Neutral layout probes only. No text or division data from any edition.
Json fixture(int n) {
  if (!Mushaf.valid(n)) return {};
  final count = switch (n) {
    440 => 13,
    604 => 3,
    3 => 15,
    _ => 7,
  };
  final words = <Json>[];
  for (var i = 0; i < count; i++) {
    final chapter = n == 604
        ? 112 + i
        : n == 1
        ? 1
        : 2;
    final ayah = n == 604 ? 1 : i + 1;
    for (var j = 1; j <= 4; j++) {
      words.add({
        'verse_key': '$chapter:$ayah',
        'line_number': i + 1 + (n == 440 ? 2 : 0),
        'position': j,
        'text_uthmani': j == 4 ? '$ayah' : 'TEST$j',
        'char_type_name': j == 4 ? 'end' : 'word',
      });
    }
  }
  return {
    'data': {
      'mushaf': Mushaf.id,
      'page': n,
      'words': words,
      'total_words': words.length,
      'juz': [1],
      'hizb': [1],
      'lines': [
        if (n == 440) ...[
          {'line_number': 1, 'line_type': 'surah_name', 'surah_number': 2},
          {
            'line_number': 2,
            'line_type': 'bismillah',
            'text': 'TEST1 TEST2 TEST3',
          },
        ],
      ],
    },
  };
}

Json syntheticChapters() => {
  'chapters': [
    for (int i = 1; i <= Mushaf.surahs; i++)
      {
        'id': i,
        'name_simple': 'Demo $i',
        'name_arabic': 'TEST $i',
        'pages': [1, 604],
        'verses_count': 15,
      },
  ],
};

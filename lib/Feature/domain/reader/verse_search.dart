part of 'reader.dart';

/// Only comparison keys are folded. The displayed verse stays verbatim.
class VerseHit {
  VerseHit(this.ref, this.page, this.text, {String? spelling})
    : _original = _fold(text),
      _spelling = _fold(spelling ?? '');
  final Verse ref;
  final int page;
  final String text;
  final String _original, _spelling;

  static final _marks = RegExp(
    r'[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED\u200E\u200F]',
  );
  static final _alef = RegExp('[أإآٱ]');
  static final _space = RegExp(r'\s+');
  static final _digits = RegExp('[٠-٩۰-۹]');
  static final _pair = RegExp(r'^(\d+)\s*[:：/ ]\s*(\d+)$');

  static String _fold(String s) => s
      .replaceAll(_marks, '')
      .replaceAll(_alef, 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ی', 'ي')
      .replaceAll('ک', 'ك')
      .replaceAll(_space, ' ')
      .trim()
      .toLowerCase();

  static bool awaitingQuery(String query) =>
      query.trim().isEmpty || _partialReference.hasMatch(query);
  static final _partialReference = RegExp(r'^\s*[0-9٠-٩۰-۹]+\s*[:：/]?\s*$');

  static List<VerseHit> find(List<VerseHit> rows, String query) {
    final key = _fold(
      query,
    ).replaceAllMapped(_digits, (m) => (m[0]!.codeUnitAt(0) & 15).toString());
    if (key.isEmpty || awaitingQuery(query)) return const [];
    final pair = _pair.firstMatch(key);
    if (pair != null) {
      final ref = (surah: int.tryParse(pair[1]!), ayah: int.tryParse(pair[2]!));
      return rows.where((v) => v.ref == ref).toList(growable: false);
    }
    return rows
        .where((v) => v._original.contains(key) || v._spelling.contains(key))
        .toList(growable: false);
  }
}

/// User-entered queries only. No recordings, verse content or page numbers.
abstract interface class VerseHistoryStore {
  Future<List<String>> recentQueries();
  Future<void> saveQueries(List<String> queries);
}

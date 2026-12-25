import '../../domain/reader/reader.dart';

const _rules = {
  'ham_wasl': TajweedRule.silent,
  'slnt': TajweedRule.silent,
  'laam_shamsiyah': TajweedRule.silent,
  'madda_normal': TajweedRule.normal,
  'madda_permissible': TajweedRule.permissible,
  'madda_necessary': TajweedRule.necessary,
  'madda_obligatory': TajweedRule.obligatory,
  'madda_obligatory_monfasel': TajweedRule.obligatory,
  'madda_obligatory_mottasel': TajweedRule.obligatory,
  'qalaqah': TajweedRule.qalqalah,
  'ikhafa_shafawi': TajweedRule.ikhfaShafawi,
  'ikhafa': TajweedRule.ikhfa,
  'iqlab': TajweedRule.iqlab,
  'idgham_shafawi': TajweedRule.idgham,
  'idgham_ghunnah': TajweedRule.idgham,
  'idgham_wo_ghunnah': TajweedRule.idgham,
  'idgham_mutajanisayn': TajweedRule.idgham,
  'idgham_mutaqaribayn': TajweedRule.idgham,
  'ghunnah': TajweedRule.ghunnah,
};

/// Preserve the provider's exact Unicode, including marks nested inside madd.
List<TajweedRun>? parseTajweed(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  final runs = <TajweedRun>[];
  final stack = <TajweedRule?>[];
  const opening = '<rule class=';
  var offset = 0;
  while (offset < value.length) {
    if (value.startsWith('<', offset)) {
      final end = value.indexOf('>', offset);
      if (end < 0) return null;
      final tag = value.substring(offset, end + 1);
      if (tag == '</rule>') {
        if (stack.isEmpty) return null;
        stack.removeLast();
      } else if (tag.startsWith(opening)) {
        final name = tag.substring(opening.length, tag.length - 1);
        if (name == 'custom-alef-maksora') {
          stack.add(stack.lastOrNull);
        } else {
          final rule = _rules[name];
          if (rule == null) return null;
          stack.add(rule);
        }
      } else {
        return null;
      }
      offset = end + 1;
    } else {
      final next = value.indexOf('<', offset);
      final end = next < 0 ? value.length : next;
      final text = value.substring(offset, end);
      if (text.contains('>')) return null;
      runs.add((text: text, rule: stack.lastOrNull));
      offset = end;
    }
  }
  return stack.isEmpty && runs.isNotEmpty ? List.unmodifiable(runs) : null;
}

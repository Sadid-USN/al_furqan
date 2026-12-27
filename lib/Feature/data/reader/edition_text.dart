import 'package:html/dom.dart';
import 'package:html/parser.dart' show parseFragment;

const _blocks = {
  'p',
  'div',
  'li',
  'blockquote',
  'section',
  'tr',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
};
const _superscript = '⁰¹²³⁴⁵⁶⁷⁸⁹';
final _digits = RegExp(r'^[0-9]+$');

/// Convert edition HTML only at read time. Keep the original sync rows intact.
String editionText(String source) {
  if (!source.contains('<') && !source.contains('&')) return source;

  final output = StringBuffer();
  var pendingBreak = false;
  void write(String value) {
    if (value.isEmpty) return;
    if (pendingBreak) {
      if (value.trim().isEmpty) return;
      if (output.isNotEmpty && !value.startsWith('\n')) output.writeln();
      pendingBreak = false;
    }
    output.write(value);
  }

  void visit(Node node) {
    if (node is Text) {
      write(node.data);
      return;
    }
    if (node is! Element) return;
    final tag = node.localName;
    switch (tag) {
      case 'script' || 'style' || 'template' || 'iframe':
        return;
      case 'br':
        pendingBreak = false;
        output.writeln();
        return;
      case 'sup':
        final label = node.text.trim();
        if (_digits.hasMatch(label)) {
          write(label.codeUnits.map((c) => _superscript[c - 0x30]).join());
          return;
        }
    }
    final block = _blocks.contains(tag);
    if (block) pendingBreak = true;
    for (final child in node.nodes) {
      visit(child);
    }
    if (block) pendingBreak = true;
  }

  for (final node in parseFragment(source).nodes) {
    visit(node);
  }
  return output.toString();
}

import 'package:al_furqan/Feature/data/reader/edition_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps visible footnote labels without internal identifiers', () {
    expect(
      editionText(
        'А<sup foot_note=123>1</sup>, Б<sup foot_note="42">20</sup>.',
      ),
      'А¹, Б²⁰.',
    );
    expect(editionText("ٹ<sup foot_note='9'>3</sup>۔"), 'ٹ³۔');
    expect(editionText('A<sup foot_note=12>*</sup> B'), 'A* B');
  });

  test('keeps paragraphs, breaks, inline text and literal symbols', () {
    expect(
      editionText('<div>A &amp; <b>B</b><br>C</div><p>D &lt; E</p>'),
      'A & B\nC\nD < E',
    );
    expect(editionText('2 < 3 & 4 > 1'), '2 < 3 & 4 > 1');
    expect(editionText('A\nB'), 'A\nB');
    expect(editionText('A<script>hidden</script><!-- comment -->B'), 'AB');
  });
}

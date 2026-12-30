import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/core/reader/design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color foreground, Color background) =>
    (foreground.computeLuminance() + .05) /
    (background.computeLuminance() + .05);

void main() {
  testWidgets(
    'night ink stays legible without bright white or a deep vignette',
    (tester) async {
      await tester.pumpWidget(
        Theme(data: readingTheme(true), child: const SizedBox()),
      );
      final context = tester.element(find.byType(SizedBox));
      final paper = context.paper;
      expect(Theme.of(context).scaffoldBackgroundColor, paper.edge);
      expect(contrast(paper.page, paper.edge), lessThan(1.1));
      for (final surface in [paper.page, paper.edge]) {
        expect(contrast(paper.ink, surface), inInclusiveRange(7, 11));
        expect(contrast(paper.label, surface), greaterThanOrEqualTo(4.5));
        final selected = Color.alphaBlend(paper.highlight, surface);
        expect(contrast(selected, surface), greaterThan(1.35));
        expect(contrast(paper.ink, selected), greaterThanOrEqualTo(4.5));
        for (final rule in TajweedRule.values) {
          expect(
            contrast(context.tajweedInk(rule), selected),
            greaterThanOrEqualTo(4.5),
            reason: rule.name,
          );
        }
      }
    },
  );
}

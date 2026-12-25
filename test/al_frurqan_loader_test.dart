import 'package:al_furqan/common/al_frurqan_loader.dart';
import 'package:al_furqan/common/assets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('loader animates only when visible and motion is allowed', (
    tester,
  ) async {
    Future<void> show({bool reduced = false, bool active = true}) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: TickerMode(
              enabled: active,
              child: const Center(child: AlFrurqanLoader(label: 'Test')),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await show();
    expect(find.bySemanticsLabel('Test'), findsOneWidget);
    final artwork = find.image(const AssetImage(ReaderAssets.loader));
    expect(artwork, findsOneWidget);
    final paint = find
        .ancestor(of: artwork, matching: find.byType(CustomPaint))
        .first;
    expect(tester.widget<CustomPaint>(paint).foregroundPainter, isNotNull);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await show(reduced: true);
    expect(artwork, findsOneWidget);
    expect(tester.widget<CustomPaint>(paint).foregroundPainter, isNull);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(active: false);
    await tester.pumpAndSettle();
    await show();
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

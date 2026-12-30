import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../../core/reader/haptics.dart';
import '../../domain/reader/reader.dart';
import 'wood_surface.dart';

part 'book_cover.dart';

class LibraryShelf extends StatelessWidget {
  const LibraryShelf({
    super.key,
    required this.groups,
    required this.current,
    required this.downloaded,
  });
  final Map<String, List<Edition>> groups;
  final Edition? current;
  final Set<Edition> downloaded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(R.l) / R.l;
        final available = box.maxWidth - R.m * 2;
        final columns =
            ((available + R.s) / (R.bookWidth * scale.clamp(1, 2) + R.s))
                .floor()
                .clamp(1, 6);
        final width = math.min(
          (available - (columns - 1) * R.s) / columns,
          R.bookWidth * 1.65,
        );
        final rows = <({String? label, List<Edition> books})>[
          for (final group in groups.entries)
            for (int i = 0; i < group.value.length; i += columns)
              (
                label: i == 0 ? group.key : null,
                books: group.value.sublist(
                  i,
                  math.min(i + columns, group.value.length),
                ),
              ),
        ];
        return Stack(
          fit: StackFit.expand,
          children: [
            const RotatedBox(
              quarterTurns: 1,
              child: WoodSurface(radius: 0, child: SizedBox.expand()),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.woodShade.withAlpha(100),
                    colors.woodShade.withAlpha(5),
                    colors.woodShade.withAlpha(5),
                    colors.woodShade.withAlpha(100),
                  ],
                  stops: const [0, .05, .95, 1],
                ),
              ),
            ),
            ListView.builder(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: R.xl),
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final row = rows[i];
                return Column(
                  children: [
                    if (row.label case final language?)
                      _ShelfLabel(language)
                    else
                      const SizedBox(height: R.xl),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: R.m),
                      child: Row(
                        spacing: R.s,
                        mainAxisAlignment: columns == 1
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: [
                          for (final book in row.books) ...[
                            SizedBox(
                              width: width,
                              child: EditionBook(
                                edition: book,
                                downloaded: downloaded.contains(book),
                                selected:
                                    book.id == current?.id &&
                                    book.tafsir == current?.tafsir,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const _Ledge(),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _ShelfLabel extends StatelessWidget {
  const _ShelfLabel(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: R.xl, vertical: R.l),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: R.xs,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.woodEdge, c.foil, c.brass, c.woodShade],
              ),
              boxShadow: [
                BoxShadow(
                  color: c.woodShade.withAlpha(95),
                  blurRadius: R.xs,
                  offset: const Offset(0, R.woodRing),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: R.l),
            child: CustomPaint(
              painter: _Plaque(c),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: R.xxl,
                  vertical: R.s,
                ),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontFamily: R.librarySerif,
                    fontFamilyFallback: R.libraryFallback,
                    fontWeight: FontWeight.bold,
                    color: c.woodInk,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The stepped shoulders stay the same size when the language wraps.
class _Plaque extends CustomPainter {
  const _Plaque(this.c);
  final ColorScheme c;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const x = R.s, r = R.xs;
    final path = Path()
      ..moveTo(x + r, 0)
      ..lineTo(w - x - r, 0)
      ..quadraticBezierTo(w - x, 0, w - x, r)
      ..quadraticBezierTo(w - x, x, w - r, x)
      ..cubicTo(w + r, x, w + r, h - x, w - r, h - x)
      ..quadraticBezierTo(w - x, h - x, w - x, h - r)
      ..quadraticBezierTo(w - x, h, w - x - r, h)
      ..lineTo(x + r, h)
      ..quadraticBezierTo(x, h, x, h - r)
      ..quadraticBezierTo(x, h - x, r, h - x)
      ..cubicTo(-r, h - x, -r, x, r, x)
      ..quadraticBezierTo(x, x, x, r)
      ..quadraticBezierTo(x, 0, x + r, 0)
      ..close();
    canvas.drawShadow(path, c.woodShade, R.xs, false);
    final bounds = Offset.zero & size;
    final paint = Paint();
    final metal = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [c.foil, c.brass, c.woodEdge, c.brass, c.foil],
    );
    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = R.xs
        ..color = c.woodEdge,
    );
    canvas.drawPath(
      path,
      paint
        ..strokeWidth = R.xs - R.rule
        ..shader = metal.createShader(bounds),
    );
    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.woodCard, Color.lerp(c.woodSheet, c.woodBase, .32)!],
        ).createShader(bounds),
    );
    canvas.drawPath(
      path,
      paint
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = R.rule
        ..color = c.brass,
    );
    for (final dx in [x, w - x]) {
      final center = Offset(dx, h / 2);
      final pin = Rect.fromCircle(center: center, radius: r - R.rule);
      canvas.drawOval(
        pin,
        paint
          ..style = PaintingStyle.fill
          ..shader = RadialGradient(
            center: Alignment.topLeft,
            radius: 1,
            colors: [c.woodLight, c.foil, c.brass, c.woodEdge],
          ).createShader(pin),
      );
    }
  }

  @override
  bool shouldRepaint(_Plaque old) => old.c != c;
}

class _Ledge extends StatelessWidget {
  const _Ledge();
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: R.shelfDepth,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: c.woodShade.withAlpha(145),
            blurRadius: R.m,
            offset: const Offset(0, R.s),
          ),
        ],
      ),
      child: WoodSurface(
        radius: R.xs,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, .22, .3, .35, .42, .82, 1],
              colors: [
                c.woodShade.withAlpha(55),
                c.woodLight.withAlpha(65),
                c.woodLight.withAlpha(150),
                c.woodShade.withAlpha(110),
                c.woodLight.withAlpha(50),
                c.woodShade.withAlpha(15),
                c.woodShade.withAlpha(125),
              ],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

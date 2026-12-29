part of 'library_shelf.dart';

class EditionBook extends StatelessWidget {
  const EditionBook({
    super.key,
    required this.edition,
    required this.selected,
    required this.downloaded,
  });
  final Edition edition;
  final bool selected, downloaded;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final action =
        (selected
                ? LocaleKeys.selected
                : downloaded
                ? LocaleKeys.onDevice
                : LocaleKeys.choose)
            .tr(context: context);
    final name = edition.name;
    final title = name.split(' · ').first;
    final binding = c.leather(
      int.tryParse(edition.id) ??
          edition.id.codeUnits.fold<int>(0, (a, b) => a + b),
    );
    final choose = hapticTap(() => Navigator.pop(context, edition));
    return Semantics(
      button: true,
      selected: selected,
      label: [name, context.language(edition.language), action].join(', '),
      excludeSemantics: true,
      onTap: choose,
      child: Tooltip(
        message: name,
        child: AspectRatio(
          aspectRatio: R.bookAspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(painter: _Binding(c, binding, selected)),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(R.s),
                  onTap: choose,
                  child: Stack(
                    children: [
                      Align(
                        alignment: const Alignment(.25, -.44),
                        child: FractionallySizedBox(
                          widthFactor: .74,
                          heightFactor: .54,
                          child: Center(
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: c.foil,
                                    fontFamily: R.librarySerif,
                                    fontFamilyFallback: R.libraryFallback,
                                    fontWeight: FontWeight.bold,
                                    height: 1.1,
                                    shadows: [
                                      Shadow(
                                        color: c.woodShade,
                                        offset: const Offset(0, R.rule),
                                      ),
                                    ],
                                  ),
                            ),
                          ),
                        ),
                      ),
                      if (downloaded)
                        Align(
                          alignment: const Alignment(.25, -.85),
                          child: FractionallySizedBox(
                            widthFactor: .72,
                            heightFactor: .09,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.language(edition.language),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: c.foil),
                              ),
                            ),
                          ),
                        ),
                      Align(
                        alignment: const Alignment(.79, .68),
                        child: Container(
                          width: R.coverBadge,
                          height: R.coverBadge,
                          decoration: BoxDecoration(
                            color: c.woodLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.brass),
                          ),
                          child: Icon(
                            selected
                                ? Icons.check_rounded
                                : downloaded
                                ? Icons.offline_pin_outlined
                                : Icons.download_rounded,
                            size: R.body,
                            color: selected ? c.leather(0) : c.woodShade,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Artwork uses a 100 by 150 design grid. Text and hit testing stay in Flutter.
class _Binding extends CustomPainter {
  const _Binding(this.colors, this.leather, this.selected);
  final ColorScheme colors;
  final Color leather;
  final bool selected;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 150);
    final dark = colors.woodShade;
    final gold = colors.brass;
    final glint = colors.foil;
    final paint = Paint();
    void panel(
      Rect rect,
      double radius,
      List<Color> tones, {
      bool vertical = false,
      List<double>? stops,
    }) {
      paint.shader = LinearGradient(
        begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
        end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
        colors: tones,
        stops: stops,
      ).createShader(rect);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        paint,
      );
    }

    const body = Rect.fromLTWH(0, 0, 100, 150);
    final edge = Color.lerp(leather, dark, .55)!;
    canvas.drawShadow(
      Path()..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(5))),
      dark,
      4,
      false,
    );
    panel(body, 5, [edge, leather, edge]);
    panel(const Rect.fromLTRB(6, 136, 98, 148), 3, [
      gold,
      colors.woodLight,
      glint,
      gold,
    ], vertical: true);
    panel(
      const Rect.fromLTRB(0, 0, 100, 138),
      4,
      [
        edge,
        Color.lerp(leather, glint, .22)!,
        leather,
        edge,
        Color.lerp(leather, glint, .14)!,
        leather,
        Color.lerp(leather, dark, .24)!,
        edge,
      ],
      stops: const [0, .034, .07, .094, .11, .16, .94, 1],
    );
    paint.shader = null;
    final rng = math.Random(31);
    for (var i = 0; i < 1800; i++) {
      paint.color = (i.isEven ? glint : dark).withAlpha(17);
      canvas.drawCircle(
        Offset(2 + rng.nextDouble() * 96, 2 + rng.nextDouble() * 134),
        rng.nextDouble() * .65,
        paint,
      );
    }
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = .65
      ..color = gold;
    for (final y in [14.0, 17.0, 121.0, 124.0]) {
      canvas.drawLine(Offset(1, y + 1), Offset(8, y), paint);
    }
    for (final y in [140.0, 143.0, 146.0]) {
      canvas.drawLine(
        Offset(10, y),
        Offset(97, y),
        paint..color = dark.withAlpha(70),
      );
    }
    paint
      ..color = selected ? glint : gold
      ..strokeWidth = selected ? 1.6 : .85;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(11, 3, 97, 135),
        const Radius.circular(3),
      ),
      paint,
    );
    paint
      ..strokeWidth = .65
      ..color = glint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(14, 6, 94, 132),
        const Radius.circular(8),
      ),
      paint,
    );
    for (final x in [15.0, 93.0]) {
      for (final y in [7.0, 131.0]) {
        canvas.drawCircle(Offset(x, y), 1.25, paint);
      }
    }
    canvas.translate(54, 109);
    for (int i = 0; i < 8; i++) {
      canvas.drawOval(const Rect.fromLTWH(-1.7, -8, 3.4, 6), paint);
      canvas.rotate(math.pi / 4);
    }
    canvas.drawCircle(Offset.zero, 2, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Binding old) =>
      old.colors != colors ||
      old.leather != leather ||
      old.selected != selected;
}

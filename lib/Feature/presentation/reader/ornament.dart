import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../common/assets.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';

/// Only used for an explicit bismillah row in the selected Mushaf.
class Basmala extends StatelessWidget {
  const Basmala({
    super.key,
    required this.source,
    required this.width,
    required this.height,
  });
  final String source;
  final double width, height;
  // Advance of the complete U+FDFD ligature in Amiri Quran, in em.
  static const _advance = 11.435;
  @override
  Widget build(BuildContext context) => Text(
    '\ufdfd',
    semanticsLabel: source,
    textDirection: TextDirection.rtl,
    textScaler: TextScaler.noScaling,
    style: TextStyle(
      inherit: false,
      fontFamily: ReaderAssets.font,
      fontWeight: FontWeight.normal,
      color: context.paper.ink,
      height: 1,
      fontSize: math.min(
        width * R.openingWidth / _advance,
        height * R.openingSize,
      ),
    ),
  );
}

class SurahBanner extends StatelessWidget {
  const SurahBanner({
    super.key,
    required this.number,
    required this.name,
    required this.size,
  });
  final int number;
  final String name;
  final double size;

  // In Quran Foundation sura_names v1 the decimal chapter digits form
  // the hex suffix of the glyph (10 → U+E010). U+E000 means “surah”.
  String get _heading {
    final code = number.toString().padLeft(3, '0');
    return String.fromCharCodes([int.parse('e$code', radix: 16), 0xe000]);
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FloralBand(context.paper.ink),
    child: Center(
      child: FractionallySizedBox(
        widthFactor: .46,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _heading,
            semanticsLabel:
                '${LocaleKeys.surahLabel.tr(context: context)} $name',
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: ReaderAssets.surahNames,
              fontWeight: FontWeight.normal,
              fontSize: size * R.bannerText,
              height: 1,
              color: context.paper.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

// A symmetric vine drawn in a 120 x 50 design space on each side.
class _FloralBand extends CustomPainter {
  const _FloralBand(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height / 22;
    final fill = Paint()..color = color;
    canvas.drawRect(
      (Offset.zero & size).deflate(stroke.strokeWidth / 2),
      stroke,
    );
    stroke.strokeWidth = size.height / 34;
    final inset = size.height / 12;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(inset),
        Radius.circular(inset),
      ),
      stroke,
    );
    for (final mirror in [false, true]) {
      canvas.save();
      canvas.translate(mirror ? size.width : 0, 0);
      canvas.scale(mirror ? -1 : 1, 1);
      final radius = math.min(size.height * .39, size.width * .041);
      final center = Offset(size.width * .21, size.height / 2);
      stroke.strokeWidth = radius / 14;
      canvas.drawCircle(center, radius, stroke);
      canvas.scale(size.width / 600, size.height / 50);
      stroke.strokeWidth = 1.6;
      canvas.drawPath(
        Path()
          ..moveTo(169, 4)
          ..cubicTo(146, 4, 156, 17, 151, 25)
          ..cubicTo(156, 33, 146, 46, 169, 46),
        stroke,
      );
      canvas.translate(6, 5);
      canvas.scale(.82, .8);
      for (final bottom in [false, true]) {
        canvas.save();
        if (bottom) {
          canvas.translate(0, 50);
          canvas.scale(1, -1);
        }
        canvas.drawPath(
          Path()
            ..moveTo(1, 25)
            ..cubicTo(23, 6, 42, 45, 67, 22)
            ..cubicTo(79, 11, 93, 25, 116, 1)
            ..moveTo(2, 24)
            ..cubicTo(1, 2, 28, 1, 21, 13)
            ..cubicTo(18, 18, 10, 14, 16, 10)
            ..moveTo(28, 22)
            ..cubicTo(35, 3, 59, 0, 64, 17)
            ..moveTo(78, 25)
            ..quadraticBezierTo(83, 9, 101, 4),
          stroke,
        );
        for (final (x, y, r) in [
          (9, 7, .2),
          (24, 16, -.7),
          (40, 10, .28),
          (53, 6, .7),
          (63, 15, -.56),
          (78, 12, .1),
          (96, 9, -.4),
          (107, 7, -.5),
        ]) {
          canvas.save();
          canvas.translate(x.toDouble(), y.toDouble());
          canvas.rotate(r);
          canvas.drawPath(
            Path()
              ..moveTo(-7, 0)
              ..quadraticBezierTo(-1, -6, 7, 0)
              ..quadraticBezierTo(3, 5, -7, 0)
              ..close(),
            fill,
          );
          canvas.restore();
        }
        canvas.restore();
      }
      for (final (x, radius) in [(32.0, 10.0), (75.0, 7.0)]) {
        canvas.save();
        canvas.translate(x, 25);
        canvas.scale(radius);
        for (var i = 0; i < 6; i++) {
          canvas.rotate(math.pi / 3);
          canvas.drawPath(
            Path()
              ..moveTo(0, .1)
              ..quadraticBezierTo(-.63, .55, 0, 1.05)
              ..quadraticBezierTo(.63, .55, 0, .1),
            fill,
          );
        }
        canvas.restore();
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FloralBand old) => old.color != color;
}

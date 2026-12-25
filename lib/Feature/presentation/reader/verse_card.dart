import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../common/assets.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';

/// Artboard coordinates are independent of screen density and UI text scaling.
class VerseCard {
  const VerseCard({
    required this.text,
    required this.caption,
    required this.credit,
    required this.mushaf,
    required this.dark,
  });

  final String text, caption, credit;
  final int mushaf;
  final bool dark;
  static const width = 400.0, scale = 3.0, margin = 36.0;
  static const head = 106.0, foot = 172.0, minimum = 500.0;

  Future<Uint8List> png() async {
    final theme = readingTheme(dark);
    final scheme = theme.colorScheme;
    final paper = theme.extension<Paper>()!;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    final verse = TextPainter(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    );
    const span = width - 2 * margin;
    try {
      // Keep long verses legible by extending the background vertically.
      for (var font = 32.0; font >= 20; font -= 1) {
        verse.text = TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: mushaf == Mushaf.kfgqpc
                ? ReaderAssets.hafs
                : ReaderAssets.font,
            fontSize: font,
            height: 1.72,
            color: paper.ink,
          ),
        );
        verse.layout(minWidth: span, maxWidth: span);
        if (verse.height <= minimum - head - foot) break;
      }
      final height = math
          .max(minimum, head + verse.height + foot)
          .ceilToDouble();
      _scene(canvas, height, scheme, paper);
      final center = head + (height - head - foot) / 2;
      verse.paint(canvas, Offset(margin, center - verse.height / 2));
      final bottom = center + verse.height / 2;
      _divider(canvas, bottom + 16, scheme.primary);
      _label(canvas, caption, bottom + 42, scheme.primary, 16);
      _label(
        canvas,
        credit,
        height - 22,
        dark ? paper.ink : scheme.onPrimary,
        11,
      );
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(
          (width * scale).round(),
          (height * scale).round(),
        );
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw Failure.invalid;
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      verse.dispose();
      if (recorder.isRecording) recorder.endRecording().dispose();
    }
  }

  void _label(Canvas canvas, String value, double y, Color color, double size) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: FontWeight.w600,
          letterSpacing: .4,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final fit = math.min(1.0, (width - 2 * margin) / painter.width);
    canvas.save();
    canvas.translate(width / 2, y);
    canvas.scale(fit);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
    painter.dispose();
  }

  void _divider(Canvas canvas, double y, Color color) {
    final pen = Paint()
      ..color = color.withValues(alpha: .65)
      ..strokeWidth = .8;
    for (final side in [-1, 1]) {
      canvas.drawLine(
        Offset(200 + side * 10, y),
        Offset(200 + side * 60, y),
        pen,
      );
      canvas.drawCircle(Offset(200 + side * 65, y), 1.3, pen);
    }
    _star(canvas, Offset(200, y), 6, pen);
  }

  void _star(Canvas c, Offset center, double radius, Paint pen) {
    final points = List.generate(
      16,
      (i) =>
          center +
          Offset.fromDirection(i * math.pi / 8, radius * (i.isEven ? 1 : .56)),
    );
    c.drawPath(Path()..addPolygon(points, true), pen);
  }

  void _scene(Canvas c, double height, ColorScheme scheme, Paper paper) {
    final area = Rect.fromLTWH(0, 0, width, height);
    final accent = scheme.primary;
    final pen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(paper.edge, accent, .32)!,
          paper.page,
          paper.page,
          Color.lerp(paper.edge, accent, .37)!,
        ],
        stops: [0, .27, .72, 1],
      ).createShader(area);
    c.drawRect(area, pen);
    pen
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7
      ..color = accent.withValues(alpha: .22);
    for (var row = 0; row < 7; row++) {
      for (var col = 0; col < 14; col++) {
        final center = Offset(col * 32.0, row * 28.0);
        for (var i = 0; i < 2; i++) {
          c.drawPath(
            Path()..addPolygon(
              List.generate(
                4,
                (k) =>
                    center +
                    Offset.fromDirection(k * math.pi / 2 + i * math.pi / 4, 18),
              ),
              true,
            ),
            pen,
          );
        }
      }
    }
    final arch = Path()
      ..moveTo(16, height)
      ..lineTo(16, 155)
      ..cubicTo(16, 75, 134, 78, 200, 15)
      ..cubicTo(266, 78, 384, 75, 384, 155)
      ..lineTo(384, height)
      ..close();
    c.drawPath(
      arch,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            paper.edge,
            paper.page,
            paper.page,
            Color.lerp(paper.edge, accent, .25)!,
          ],
          stops: [0, .28, .7, 1],
        ).createShader(area),
    );
    pen
      ..color = accent.withValues(alpha: .6)
      ..strokeWidth = 1.2;
    c.drawPath(arch, pen);
    c.save();
    c.translate(6, 7);
    c.scale(.97, 1);
    pen.strokeWidth = .6;
    c.drawPath(arch, pen);
    c.restore();
    pen
      ..style = PaintingStyle.fill
      ..color = accent;
    final moon = Path.combine(
      PathOperation.difference,
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(200, 74), radius: 17)),
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(206, 69), radius: 15)),
    );
    c.drawPath(moon, pen);
    _star(c, const Offset(209, 70), 5, pen);
    for (final x in [149.0, 251.0]) {
      _star(c, Offset(x, 78), 3, pen);
    }
    c.save();
    c.translate(0, height);
    for (var i = 0; i < 3; i++) {
      pen.color = accent.withValues(alpha: .12 + i * .08);
      c.drawPath(
        Path()
          ..moveTo(0, -96 + i * 12)
          ..quadraticBezierTo(95, -55, 200, -82 + i * 12)
          ..quadraticBezierTo(290, -104 + i * 12, 400, -87 + i * 12)
          ..lineTo(400, 0)
          ..lineTo(0, 0)
          ..close(),
        pen,
      );
    }
    pen.color = dark ? paper.edge : accent;
    c.drawRect(const Rect.fromLTWH(0, -38, width, 38), pen);
    for (final x in [42.0, 102.0, 298.0, 358.0]) {
      final top = x == 42 || x == 358 ? -105.0 : -86.0;
      c.drawPath(
        Path()
          ..moveTo(x - 4, -36)
          ..lineTo(x - 2, top + 14)
          ..lineTo(x, top)
          ..lineTo(x + 2, top + 14)
          ..lineTo(x + 4, -36)
          ..close(),
        pen,
      );
      for (final dy in [19.0, 32.0]) {
        c.drawRect(Rect.fromLTWH(x - 5, top + dy, 10, 2), pen);
      }
    }
    for (final (x, r) in [
      (0.0, 28.0),
      (71.0, 22.0),
      (136.0, 24.0),
      (200.0, 44.0),
      (264.0, 24.0),
      (329.0, 22.0),
      (400.0, 28.0),
    ]) {
      c.save();
      c.translate(x, -37);
      c.scale(r);
      c.drawPath(
        Path()
          ..moveTo(-1, 0)
          ..cubicTo(-1, -.65, -.35, -.67, 0, -1.1)
          ..cubicTo(.35, -.67, 1, -.65, 1, 0)
          ..close(),
        pen,
      );
      c.drawRect(const Rect.fromLTWH(-.018, -1.3, .036, .3), pen);
      c.drawCircle(const Offset(0, -1.3), .042, pen);
      c.restore();
    }
    c.restore();
  }
}

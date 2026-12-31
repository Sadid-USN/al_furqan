import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../common/assets.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';

/// The preview and high-resolution export use exactly the same layout.
class VerseCard extends CustomPainter {
  VerseCard({
    required this.text,
    required this.caption,
    required this.credit,
    required this.mushaf,
    required this.tone,
    this.translation,
    this.author,
  });

  final String text, caption, credit;
  final String? translation, author;
  final int mushaf;
  final CardTone tone;
  static const width = 400.0, scale = 3.0, margin = 36.0;
  static const head = 100.0, foot = 172.0, minimum = 500.0;
  static const maxCombined = 760.0, gap = 24.0;
  late final double height = _layout(null);
  bool get fitsBoth => height <= maxCombined;

  double _layout(Canvas? canvas) {
    const span = width - 2 * margin;
    final arabic = TextPainter(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    );
    final meaning = TextPainter(
      textDirection:
          RegExp(
            r'^[^\p{L}]*[\u0590-\u08ff]',
            unicode: true,
          ).hasMatch(translation ?? '')
          ? TextDirection.rtl
          : TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    final both = text.isNotEmpty && translation != null;
    var content = 0.0;
    try {
      for (var step = 0; step <= 6; step++) {
        content = both ? gap : 0;
        if (text.isNotEmpty) {
          arabic.text = TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: mushaf == Mushaf.kfgqpc
                  ? ReaderAssets.hafs
                  : ReaderAssets.font,
              fontSize: 32.0 - 2 * step,
              height: 1.72,
              color: tone.ink,
            ),
          );
          arabic.layout(minWidth: span, maxWidth: span);
          content += arabic.height;
        }
        if (translation != null) {
          meaning.text = TextSpan(
            text: translation,
            style: TextStyle(
              fontFamily: ReaderAssets.quoteFont,
              fontSize: 22.0 - step,
              height: 1.48,
              color: tone.ink,
            ),
          );
          meaning.layout(minWidth: span, maxWidth: span);
          content += meaning.height + gap;
        }
        if (content <= minimum - head - foot) break;
      }
      final h = math.max(minimum, head + content + foot).ceilToDouble();
      if (canvas == null) return h;
      _scene(canvas, h, tone);
      var y = head + (h - head - foot - content) / 2;
      if (text.isNotEmpty) {
        arabic.paint(canvas, Offset(margin, y));
        y += arabic.height;
      }
      if (both) {
        _divider(canvas, y + gap / 2, tone.accent);
        y += gap;
      }
      if (translation != null) {
        meaning.paint(canvas, Offset(margin, y));
        y += meaning.height;
        _label(canvas, author!, y + gap / 2, tone.accent, 13);
        y += gap;
      }
      _divider(canvas, y + 16, tone.accent);
      _label(canvas, caption, y + 42, tone.accent, 16);
      _label(canvas, credit, h - 92, tone.accent, 13);
      return h;
    } finally {
      arabic.dispose();
      meaning.dispose();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / width);
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, width, height),
        const Radius.circular(R.xxl),
      ),
      doAntiAlias: true,
    );
    _layout(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(VerseCard oldDelegate) => oldDelegate != this;

  Future<Uint8List> png() async {
    final recorder = ui.PictureRecorder();
    try {
      paint(Canvas(recorder), Size(width * scale, height * scale));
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

  void _pattern(Canvas c, Paint pen) {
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
  }

  Path _frame(double h, double inset) {
    final left = 16 + inset, right = width - left;
    return Path()
      ..moveTo(left, 155)
      ..cubicTo(left, 75 + inset, 134, 78 + inset, 200, 15 + inset)
      ..cubicTo(266, 78 + inset, right, 75 + inset, right, 155)
      ..lineTo(right, h - 155)
      ..cubicTo(right, h - 75 - inset, 266, h - 78 - inset, 200, h - 15 - inset)
      ..cubicTo(134, h - 78 - inset, left, h - 75 - inset, left, h - 155)
      ..close();
  }

  void _scene(Canvas c, double height, CardTone paper) {
    final area = Rect.fromLTWH(0, 0, width, height);
    final accent = paper.accent;
    Shader gradient(Color edge) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [edge, paper.page, paper.page, edge],
      stops: const [0, .28, .72, 1],
    ).createShader(area);
    c.drawRect(
      area,
      Paint()..shader = gradient(Color.lerp(paper.edge, accent, .32)!),
    );
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7
      ..color = accent.withValues(alpha: .22);
    _pattern(c, pen);
    c.save();
    c.translate(0, height);
    c.scale(1, -1);
    _pattern(c, pen);
    c.restore();
    final arch = _frame(height, 0);
    c.drawPath(arch, Paint()..shader = gradient(paper.edge));
    pen
      ..color = accent.withValues(alpha: .6)
      ..strokeWidth = 1.2;
    c.drawPath(arch, pen);
    c.drawPath(_frame(height, 6), pen..strokeWidth = .6);
  }
}

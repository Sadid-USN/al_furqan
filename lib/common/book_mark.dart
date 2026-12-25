import 'dart:math' as math;
import 'dart:ui';

/// Animated foil and paper above the static ivory relief. Coordinates match
/// the original artwork so that both ends of the binding stay fixed.
abstract final class BookMark {
  static const extent = 1254.0;
  static const _gold = Color(0xffb57220);
  static const _light = Color(0xffffe095);
  static const _white = Color(0xffffffff);
  static const _ink = Color(0xff733908);
  static const _spine = Offset(627, 700);

  // u runs from the binding to the free edge. v runs down the page.
  static Offset _point(double u, double v, double turn) {
    final lift = math.sin(turn);
    final angle = turn + .48 * (1 - u) * lift;
    final width = 365 + 93 * v;
    final arch = (64 + 51 * v) * (1 - math.pow(1 - u, 4));
    return _spine +
        Offset(
          -width * u * math.cos(angle),
          244 * v - arch - width * u * math.sin(angle) * .86,
        );
  }

  static Path _sheet(double angle, double inset) {
    const steps = 16;
    final p = Path();
    for (var i = 0; i <= steps; i++) {
      final u = inset + (1 - 2 * inset) * i / steps;
      final a = _point(u, inset, angle);
      if (i == 0) {
        p.moveTo(a.dx, a.dy);
      } else {
        p.lineTo(a.dx, a.dy);
      }
    }
    for (var i = steps; i >= 0; i--) {
      final u = inset + (1 - 2 * inset) * i / steps;
      final b = _point(u, 1 - inset, angle);
      p.lineTo(b.dx, b.dy);
    }
    return p..close();
  }

  static Paint _line(double width, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width
    ..color = color;

  static void draw(Canvas canvas, double phase) {
    final t = (phase / .86).clamp(0.0, 1.0);
    final angle = math.pi * t * t * (3 - 2 * t);
    final lift = math.sin(angle);
    if (lift > .001) {
      final alpha = math.min(1.0, lift * 6);
      final page = _sheet(angle, 0);
      final edge = _point(1, 0, angle);
      canvas.drawPath(
        page.shift(Offset(12 * lift, 24 * lift)),
        Paint()
          ..color = _ink.withValues(alpha: .35 * alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 21),
      );
      canvas.drawPath(
        page,
        Paint()
          ..shader = Gradient.linear(
            _spine,
            edge,
            [
              const Color(0xffd39b4c).withValues(alpha: alpha),
              const Color(0xfffff1d2).withValues(alpha: alpha),
              _white.withValues(alpha: alpha),
              _light.withValues(alpha: alpha),
            ],
            const [0, .24, .76, 1],
          ),
      );
      canvas.drawPath(page, _line(6, _gold.withValues(alpha: alpha)));
      canvas.drawPath(
        _sheet(angle, .105),
        _line(8, _gold.withValues(alpha: .72 * alpha)),
      );
      canvas.drawPath(
        _sheet(angle, .15),
        _line(4, _gold.withValues(alpha: .6 * alpha)),
      );
      _glint(canvas, edge, lift);
    }
    for (final spark in _sparks) {
      final t = (phase - spark.start) / .4;
      if (t <= 0 || t >= 1) continue;
      _glint(
        canvas,
        spark.origin + spark.travel * t,
        math.sin(math.pi * t) * spark.strength,
      );
    }
  }

  static const _sparks = [
    (
      origin: Offset(327, 630),
      travel: Offset(-50, -220),
      start: .01,
      strength: 1.0,
    ),
    (
      origin: Offset(528, 551),
      travel: Offset(-65, -235),
      start: .15,
      strength: .72,
    ),
    (
      origin: Offset(740, 405),
      travel: Offset(0, -158),
      start: .27,
      strength: .88,
    ),
    (
      origin: Offset(915, 586),
      travel: Offset(84, -190),
      start: .43,
      strength: 1.0,
    ),
    (
      origin: Offset(795, 705),
      travel: Offset(56, -180),
      start: .59,
      strength: .74,
    ),
  ];

  static void _glint(Canvas canvas, Offset point, double power) {
    canvas.drawCircle(
      point,
      128,
      Paint()
        ..shader = Gradient.radial(
          point,
          128,
          [
            _light.withValues(alpha: power),
            _gold.withValues(alpha: .64 * power),
            _gold.withValues(alpha: 0),
          ],
          const [0, .42, 1],
        ),
    );
    canvas.save();
    canvas.translate(point.dx, point.dy);
    canvas.scale(power);
    canvas.drawPath(_star, _line(9, _light));
    canvas.drawPath(_star, Paint()..color = _white);
    canvas.restore();
  }

  static final _star = Path()
    ..moveTo(0, -95)
    ..quadraticBezierTo(7, -6, 73, 0)
    ..quadraticBezierTo(7, 6, 0, 95)
    ..quadraticBezierTo(-7, 6, -73, 0)
    ..quadraticBezierTo(-7, -6, 0, -95);
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import 'wood_surface.dart';

/// A short history of the input envelope travels out from the microphone.
class VoiceWaveform extends HookWidget {
  const VoiceWaveform({
    super.key,
    required this.levels,
    required this.listening,
  });
  final Stream<double> levels;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final clock = useAnimationController(duration: _Trail.lifetime);
    final trail = useMemoized(() => _Trail(clock), [clock]);
    useEffect(() {
      if (!listening || reduced) return null;
      final subscription = levels.listen(trail.push);
      return () {
        unawaited(subscription.cancel());
        trail.clear();
      };
    }, [levels, listening, reduced, trail]);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: R.l),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _WavePainter(trail, colors),
            size: const Size(R.waveWidth, R.waveHeight),
          ),
        ),
      ),
    );
  }
}

class VoiceMicDisc extends StatelessWidget {
  const VoiceMicDisc({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: colors.woodShade.withAlpha(60),
            blurRadius: R.xs,
            offset: const Offset(0, R.woodRing),
          ),
        ],
      ),
      child: ClipOval(
        child: WoodSurface(
          radius: R.waveMic / 2,
          child: Container(
            width: R.waveMic,
            height: R.waveMic,
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.woodEdge, width: R.rule),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Trail {
  _Trail(this.clock);
  static final lifetime = R.waveTravel + R.waveAttack + R.waveRelease;
  final AnimationController clock;
  final _samples = <({int time, double level})>[];
  Timer? _expiry;
  int get _now => clock.lastElapsedDuration?.inMilliseconds ?? 0;

  void push(double level) {
    if (level <= 0) return;
    if (!clock.isAnimating) clock.repeat();
    final now = _now;
    _samples.removeWhere((s) => now - s.time >= lifetime.inMilliseconds);
    if (_samples.isNotEmpty && _samples.last.time == now) {
      level = math.max(level, _samples.removeLast().level);
    }
    _samples.add((time: now, level: level));
    _expiry?.cancel();
    _expiry = Timer(lifetime, clear);
  }

  void clear() {
    _expiry?.cancel();
    _samples.clear();
    clock.reset();
  }

  double amplitude(double delay) {
    final time = _now - delay;
    final attack = R.waveAttack.inMilliseconds;
    final release = R.waveRelease.inMilliseconds;
    var peak = 0.0;
    for (final sample in _samples) {
      final age = time - sample.time;
      if (age < 0) break;
      if (age >= attack + release) continue;
      final envelope = age < attack
          ? Curves.easeOutCubic.transform(age / attack)
          : 1 - Curves.easeInOut.transform((age - attack) / release);
      peak = math.max(peak, envelope * sample.level);
    }
    return peak;
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.trail, this.colors) : super(repaint: trail.clock);
  final _Trail trail;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final peak = trail.amplitude(0);
    final radius = R.waveMic / 2;
    final paint = Paint()
      ..color = colors.primary.withValues(alpha: .06 + .10 * peak);
    canvas.drawCircle(center, radius + R.xs + R.s * peak, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = R.rule
      ..color = colors.primary.withValues(alpha: .25 + .35 * peak);
    canvas.drawCircle(center, radius + R.xs + R.xs * peak, paint);
    final inset = radius + R.l;
    final span = center.dx - inset - R.waveStroke;
    paint
      ..strokeCap = StrokeCap.round
      ..strokeWidth = R.waveStroke;
    for (var i = 0; i < R.waveBars; i++) {
      final fraction = i / (R.waveBars - 1);
      final strength = trail.amplitude(fraction * R.waveTravel.inMilliseconds);
      final taper = 1 - .75 * fraction * fraction;
      final half = R.rule + strength * taper * (center.dy - R.s);
      final x = inset + span * fraction;
      paint.color = Color.lerp(
        colors.woodEdge,
        colors.primary,
        strength,
      )!.withValues(alpha: (.46 + .54 * strength) * (1 - .4 * fraction));
      for (final dx in [-x, x]) {
        canvas.drawLine(
          center + Offset(dx, -half),
          center + Offset(dx, half),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.colors != colors || old.trail != trail;
}

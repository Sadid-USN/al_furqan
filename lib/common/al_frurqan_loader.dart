import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../core/reader/design.dart';
import '../core/localization.dart';
import 'assets.dart';
import 'book_mark.dart';

/// The reader's indeterminate loading indicator, with an RTL page turn.
class AlFrurqanLoader extends HookWidget {
  const AlFrurqanLoader({super.key, this.size = R.loaderSize, this.label})
    : assert(size > 0);

  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final motion = !MediaQuery.disableAnimationsOf(context);
    final turn = useAnimationController(duration: R.loaderTurn);
    useEffect(() {
      if (motion) {
        turn.repeat();
      } else {
        turn.stop();
      }
      return null;
    }, [motion, turn]);
    return Semantics(
      label: label ?? LocaleKeys.loading.tr(context: context),
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * .225),
            child: CustomPaint(
              foregroundPainter: motion ? _LoaderPainter(turn) : null,
              child: Image.asset(
                ReaderAssets.loader,
                excludeFromSemantics: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter(this.turn) : super(repaint: turn);
  final Animation<double> turn;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / BookMark.extent;
    if (scale <= 0) return;
    canvas.save();
    canvas.scale(scale);
    BookMark.draw(canvas, turn.value);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoaderPainter oldDelegate) => oldDelegate.turn != turn;
}

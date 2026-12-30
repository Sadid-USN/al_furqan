import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';

class SearchCaret extends HookWidget {
  const SearchCaret({
    super.key,
    required this.enabled,
    required this.focus,
    required this.scroll,
    required this.controller,
    required this.child,
  });

  final bool enabled;
  final FocusNode focus;
  final ScrollController scroll;
  final TextEditingController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cycle = useAnimationController(duration: R.caretCycle);
    useEffect(() {
      if (!enabled) return null;
      Timer? pause;
      void schedule() {
        pause?.cancel();
        if (focus.hasFocus && controller.selection.isCollapsed) {
          pause = Timer(R.caretPause, () => cycle.forward(from: 0));
        }
      }

      void restart() {
        cycle.reset();
        schedule();
      }

      void onStatus(AnimationStatus status) {
        if (status == AnimationStatus.completed) schedule();
      }

      focus.addListener(restart);
      controller.addListener(restart);
      cycle.addStatusListener(onStatus);
      restart();
      return () {
        pause?.cancel();
        cycle.removeStatusListener(onStatus);
        cycle.stop();
        controller.removeListener(restart);
        focus.removeListener(restart);
      };
    }, [enabled, focus, controller, cycle]);
    return CustomPaint(
      foregroundPainter: enabled
          ? _CaretPainter(
              context,
              focus,
              controller,
              scroll,
              cycle,
              context.colors.primary,
            )
          : null,
      child: child,
    );
  }
}

class _CaretPainter extends CustomPainter {
  _CaretPainter(
    this.context,
    this.focus,
    this.controller,
    ScrollController scroll,
    this.cycle,
    this.color,
  ) : super(repaint: Listenable.merge([focus, controller, scroll, cycle]));

  final BuildContext context;
  final FocusNode focus;
  final TextEditingController controller;
  final Animation<double> cycle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final selection = controller.selection;
    if (!focus.hasFocus || !selection.isValid || !selection.isCollapsed) return;
    // Use Flutter's own glyph layout, including RTL affinity and horizontal scroll.
    final editable = focus.context
        ?.findAncestorStateOfType<EditableTextState>()
        ?.renderEditable;
    if (editable == null || editable.floatingCursorOn) return;
    final rect = editable.getLocalRectForCaret(selection.extent);
    if (rect.right < 0 || rect.left > editable.size.width) return;
    final center = editable.localToGlobal(
      rect.center,
      ancestor: context.findRenderObject(),
    );
    final scale = Curves.easeInOut.transform((2 * cycle.value - 1).abs());
    final caret = Rect.fromCenter(
      center: center,
      width: rect.width,
      height: rect.height * scale,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(caret, Radius.circular(rect.width / 2)),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_CaretPainter oldDelegate) =>
      color != oldDelegate.color ||
      controller != oldDelegate.controller ||
      focus != oldDelegate.focus;
}

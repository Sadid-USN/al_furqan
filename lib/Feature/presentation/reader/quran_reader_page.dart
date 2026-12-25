import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'reader_bloc.dart';
import 'paper.dart';
import 'controls.dart';

class QuranReaderPage extends HookWidget {
  const QuranReaderPage({super.key});
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    final accessible = MediaQuery.accessibleNavigationOf(context);
    useEffect(() {
      bloc.accessible(accessible);
      return null;
    }, [accessible]);

    return Scaffold(
      body: SafeArea(
        child: BlocSelector<QuranReaderBloc, ReaderState, bool>(
          selector: (state) => state.ready,
          builder: (_, ready) => ready
              ? const ReaderBook()
              : const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class ReaderBook extends HookWidget {
  const ReaderBook({super.key});
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    final p = context.select((QuranReaderBloc b) => b.state.position);
    final flipping = context.select((QuranReaderBloc b) => b.state.flipping);
    final controls = context.select((QuranReaderBloc b) => b.state.panels);
    final pager = usePageController(initialPage: p.page - 1, keepPage: false);
    final motion = !MediaQuery.disableAnimationsOf(context);
    final anim = useAnimationController(duration: R.flip);
    useEffect(() {
      if (flipping) {
        if (motion) {
          anim.forward(from: 0).whenCompleteOrCancel(() {
            if (context.mounted && !bloc.isClosed) bloc.add(FlipDone());
          });
        } else {
          bloc.add(FlipDone());
        }
      }
      return null;
    }, [flipping]);
    useEffect(() {
      if (!p.informed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t('informed')), showCloseIcon: true),
          );
          bloc.add(Informed());
        });
      }
      return null;
    }, const []);
    void go(int n) {
      if (!Mushaf.valid(n) || flipping) return;
      if (!motion || (n - p.page).abs() > 1) {
        pager.jumpToPage(n - 1);
      } else {
        pager.animateToPage(
          n - 1,
          duration: R.turn,
          curve: Curves.easeOutCubic,
        );
      }
    }

    return BlocListener<QuranReaderBloc, ReaderState>(
      listenWhen: (a, b) => !a.storageError && b.storageError,
      listener: (c, s) =>
          ScaffoldMessenger.of(c)
              .showSnackBar(SnackBar(content: Text(c.t('storage')))),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            ignoring: flipping,
            child: NotificationListener<ScrollNotification>(
              onNotification: (note) {
                if (note is ScrollStartNotification) bloc.add(const Pin(true));
                if (note is ScrollEndNotification) bloc.add(const Pin(false));
                return false;
              },
              child: PageView.builder(
                controller: pager,
                reverse: true,
                itemCount: Mushaf.last,
                onPageChanged: (i) => bloc.add(Turn(i + 1)),
                itemBuilder: (c, index) => Semantics(
                  onTap: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    bloc.add(Touch());
                  },
                  onTapHint: context.t('controls'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      bloc.add(Touch());
                    },
                    onDoubleTap: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      bloc.add(Flip());
                    },
                    child: PageRotation(
                      number: index + 1,
                      animation: anim,
                      animate: motion && flipping,
                      back: p.back,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (controls && !flipping) ReaderControls(go: go),
        ],
      ),
    );
  }
}

class PageRotation extends StatelessWidget {
  const PageRotation({
    super.key,
    required this.number,
    required this.animation,
    required this.animate,
    required this.back,
  });
  final int number;
  final Animation<double> animation;
  final bool animate, back;

  @override
  Widget build(BuildContext context) {
    // Keep layout and shaping out of the animation tick.
    final original = RepaintBoundary(
      child: ReaderPaper(number: number, back: false),
    );
    final reverse = RepaintBoundary(
      child: ReaderPaper(number: number, back: true),
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (c, _) {
        final t = animate ? Curves.easeInOut.transform(animation.value) : 1.0;
        // One edge crossing per gesture. Counter-rotate the second face
        // so its glyphs are upright, and undo the turn on the way back.
        final pastEdge = t >= .5;
        final face = (pastEdge ? t - 1 : t) * math.pi * (back ? 1 : -1);
        final showBack = pastEdge ? back : !back;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, R.perspective)
            ..rotateY(face),
          child: showBack ? reverse : original,
        );
      },
    );
  }
}

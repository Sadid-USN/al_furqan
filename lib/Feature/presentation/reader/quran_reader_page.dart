import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'reader_loader.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'reader_bloc.dart';
import 'audio_bloc.dart';
import '../../domain/reader/audio.dart';
import 'listening_guard.dart';
import 'listening_dialog.dart';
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
              ? BlocProvider(
                  create: (_) => ListeningGuard(),
                  child: const ReaderBook(),
                )
              : const Center(child: ReaderLoader()),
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
    final guard = context.watch<ListeningGuard>();
    final playing = context.select(
      (QuranAudioBloc a) => a.state.status == Playback.playing,
    );
    final restricted = guard.locked || (guard.warned && playing);
    void preventTurn() {
      if (guard.locked) {
        ListeningDialog.open(context);
      } else {
        guard.add(VerseInterrupted());
      }
    }

    final p = context.select((QuranReaderBloc b) => b.state.position);
    final flipping = context.select((QuranReaderBloc b) => b.state.flipping);
    // Keep transforms local to one face and viewport. Rebuild the pager only
    // when the gesture switches between reading and magnified navigation.
    final parallel = context.select((QuranReaderBloc b) => b.state.parallel);
    final zoom = useTransformationController(
      keys: [p.page, p.back, parallel, MediaQuery.sizeOf(context)],
    );
    final magnified = useListenableSelector(
      zoom,
      () => zoom.value.getMaxScaleOnAxis() > 1 + precisionErrorTolerance,
    );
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
            SnackBar(
              content: Text(LocaleKeys.informed.tr(context: context)),
              showCloseIcon: true,
            ),
          );
          bloc.add(Informed());
        });
      }
      return null;
    }, const []);
    void go(int n) {
      if (!Mushaf.valid(n) || flipping || n == p.page) return;
      if (restricted) {
        preventTurn();
        return;
      }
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

    final nextPage = context.select(
      (QuranAudioBloc audio) => audio.state.nextPage,
    );
    useEffect(() {
      if (nextPage == null ||
          nextPage != p.page + 1 ||
          flipping ||
          restricted) {
        return null;
      }
      // Wait for a concurrent side flip and for the listening guard to reset.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted ||
            !pager.hasClients ||
            bloc.state.flipping ||
            bloc.state.position.page != p.page ||
            context.read<QuranAudioBloc>().state.nextPage != nextPage) {
          return;
        }
        go(nextPage);
      });
      return null;
    }, [nextPage, p.page, flipping, restricted]);

    return MultiBlocListener(
      listeners: [
        BlocListener<ListeningGuard, int>(
          listenWhen: (_, count) => count >= ListeningGuard.threshold,
          listener: (c, _) => ListeningDialog.open(c),
        ),
        BlocListener<QuranAudioBloc, AudioState>(
          listenWhen: (a, b) =>
              a.status != b.status &&
              (b.status == Playback.ended ||
                  b.status == Playback.failed ||
                  b.status == Playback.idle ||
                  (guard.locked && a.recording != null && b.recording == null)),
          listener: (_, _) => guard.add(ListeningReset()),
        ),
        BlocListener<QuranReaderBloc, ReaderState>(
          listenWhen: (before, after) =>
              before.position.page != after.position.page ||
              (before.current == null &&
                  (after.current != null ||
                      before.errors[before.position.page] !=
                          after.errors[after.position.page])),
          listener: (c, s) => c.read<QuranAudioBloc>().add(
            AudioPageChanged(
              s.current?.refs,
              page: s.position.page,
              error: s.errors[s.position.page],
            ),
          ),
        ),
        BlocListener<QuranReaderBloc, ReaderState>(
          listenWhen: (a, b) => !a.storageError && b.storageError,
          listener: (c, s) => ScaffoldMessenger.of(c).showSnackBar(
            SnackBar(content: Text(LocaleKeys.storage.tr(context: c))),
          ),
        ),
      ],
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            ignoring: flipping,
            child: GestureDetector(
              onHorizontalDragEnd: restricted && !magnified
                  ? (_) => preventTurn()
                  : null,
              child: NotificationListener<ScrollNotification>(
                onNotification: (note) {
                  if (note is ScrollStartNotification) {
                    bloc.add(const Pin(true));
                  }
                  if (note is ScrollEndNotification) bloc.add(const Pin(false));
                  return false;
                },
                child: PageView.builder(
                  physics: restricted || magnified
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  controller: pager,
                  reverse: Directionality.of(context) == TextDirection.ltr,
                  itemCount: Mushaf.last,
                  onPageChanged: (i) {
                    if (i + 1 == bloc.state.position.page) return;
                    final status = context.read<QuranAudioBloc>().state.status;
                    if (guard.locked ||
                        guard.warned && status == Playback.playing) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!context.mounted || !pager.hasClients) return;
                        pager.jumpToPage(bloc.state.position.page - 1);
                        preventTurn();
                      });
                      return;
                    }
                    if (status == Playback.playing) {
                      guard.add(VerseInterrupted());
                    } else if (status != Playback.loading) {
                      guard.add(ListeningReset());
                    }
                    bloc.add(Turn(i + 1));
                  },
                  itemBuilder: (c, index) => Semantics(
                    onTap: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      bloc.add(Touch());
                    },
                    onTapHint: LocaleKeys.controls.tr(context: context),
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
                        zoom: index + 1 == p.page ? zoom : null,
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
          ),
          if (controls && !flipping) ReaderControls(go: go),
        ],
      ),
    );
  }
}

class PageRotation extends HookWidget {
  const PageRotation({
    super.key,
    required this.number,
    required this.zoom,
    required this.animation,
    required this.animate,
    required this.back,
  });
  final int number;
  final TransformationController? zoom;
  final Animation<double> animation;
  final bool animate, back;

  @override
  Widget build(BuildContext context) {
    final parallel = context.select((QuranReaderBloc b) => b.state.parallel);
    final bucket = useMemoized(PageStorageBucket.new, [number, parallel]);
    // Keep layout and shaping out of the animation tick.
    final original = RepaintBoundary(
      child: PageStorage(
        bucket: bucket,
        child: ReaderPaper(number: number, back: false, zoom: zoom),
      ),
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

import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'voice_names.dart';
import 'download_bloc.dart';
import 'voice_sheet.dart';
import 'wood_surface.dart';

String recordingName(BuildContext context, Voice voice) {
  final style = voiceStyle(voice.style);
  return [context.voiceLabel(voice), ?style].join(' · ');
}

class AudioDownloadRing extends StatelessWidget {
  const AudioDownloadRing({
    super.key,
    required this.job,
    this.showCancelIcon = false,
  });
  final bool showCancelIcon;
  final SaveSurah job;

  @override
  Widget build(BuildContext context) {
    final done = context.select((DownloadBloc b) => b.state.completed);
    final total = job.chapter.count;
    final colors = context.colors;
    final cancel = LocaleKeys.stopDownload.tr(context: context);
    final count = '$done/$total';
    return Semantics(
      value: '${job.chapter.transliteration} · $count',
      child: IconButton(
        tooltip: cancel,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(
          width: R.touch,
          height: R.touch,
        ),
        onPressed: hapticTap(
          () => context.read<DownloadBloc>().add(CancelAudio()),
        ),
        icon: TweenAnimationBuilder<double>(
          key: ObjectKey(job),
          tween: Tween(begin: 0, end: done / total),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : R.turn,
          curve: Curves.easeOut,
          builder: (_, fraction, child) => CustomPaint(
            painter: _SegmentRing(
              fraction,
              colors.primary,
              colors.outline.withValues(alpha: .45),
            ),
            child: child,
          ),
          child: SizedBox.square(
            dimension: R.downloadDiameter,
            child: showCancelIcon
                ? Icon(Icons.close_rounded, size: R.body, color: colors.primary)
                : Padding(
                    padding: const EdgeInsets.all(R.downloadStroke + R.rule),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ExcludeSemantics(
                        child: Text(
                          count,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                fontSize: R.downloadCountSize,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                color: colors.onSurface,
                              ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SegmentRing extends CustomPainter {
  const _SegmentRing(this.fraction, this.active, this.track);
  final double fraction;
  final Color active, track;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 2 * math.pi / R.downloadDashes;
    const gap = step * R.downloadGap;
    final bounds = (Offset.zero & size).deflate(R.downloadStroke / 2);
    final pen = Paint()
      ..strokeWidth = R.downloadStroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < R.downloadDashes; i++) {
      final start = -math.pi / 2 + i * step + gap / 2;
      final fill = (fraction * R.downloadDashes - i).clamp(0.0, 1.0);
      canvas.drawArc(bounds, start, step - gap, false, pen..color = track);
      if (fill > 0) {
        canvas.drawArc(
          bounds,
          start,
          (step - gap) * fill,
          false,
          pen..color = active,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SegmentRing old) =>
      old.fraction != fraction || old.active != active || old.track != track;
}

Future<void> confirmRemoval(
  BuildContext context,
  Voice voice, {
  int? number,
  String? title,
}) async {
  final bloc = context.read<DownloadBloc>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => WoodTheme(
      child: _RemovalDialog(voice: voice, single: number != null, title: title),
    ),
  );
  if (confirmed == true && !bloc.isClosed) {
    bloc.add(DeleteAudio(voice.id, surah: number));
  }
}

class _RemovalDialog extends StatelessWidget {
  const _RemovalDialog({
    required this.voice,
    required this.single,
    required this.title,
  });
  final Voice voice;
  final bool single;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final question = (single ? LocaleKeys.removeSurah : LocaleKeys.removeVoice)
        .tr(context: context);
    return AlertDialog(
      scrollable: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: c.woodSheet,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.woodEdge),
        borderRadius: BorderRadius.circular(R.radius),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: R.xl, vertical: R.l),
      titlePadding: EdgeInsets.zero,
      title: WoodSurface(
        radius: 0,
        child: Padding(
          padding: const EdgeInsets.all(R.l),
          child: Row(
            children: [
              Icon(
                single
                    ? Icons.delete_outline_rounded
                    : Icons.delete_sweep_outlined,
                color: c.woodError,
              ),
              const SizedBox(width: R.m),
              Expanded(
                child: Text(
                  question,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: c.woodInk,
                    fontWeight: FontWeight.bold,
                    fontFamily: R.librarySerif,
                    fontFamilyFallback: R.libraryFallback,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      contentPadding: const EdgeInsets.all(R.l),
      content: Text(
        [recordingName(context, voice), ?title].join('\n'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: c.woodInk),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(R.m, 0, R.m, R.l),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowButtonSpacing: R.s,
      actions: [
        WoodControl(
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: c.woodInk,
              padding: const EdgeInsets.symmetric(horizontal: R.l),
            ),
            onPressed: hapticTap(() => Navigator.pop(context, false)),
            child: Text(LocaleKeys.close.tr(context: context)),
          ),
        ),
        WoodControl(
          accent: true,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: c.woodOnKey,
              padding: const EdgeInsets.symmetric(horizontal: R.l),
            ),
            onPressed: hapticTap(() => Navigator.pop(context, true)),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(LocaleKeys.deleteAudio.tr(context: context)),
          ),
        ),
      ],
    );
  }
}

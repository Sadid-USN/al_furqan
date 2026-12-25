import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'download_bloc.dart';
import 'voice_sheet.dart';

String recordingName(Voice voice) {
  final style = voiceStyle(voice.style);
  return [
    voice.name.isEmpty ? '${LocaleKeys.voice.tr()} ${voice.id}' : voice.name,
    ?style,
  ].join(' · ');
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
        onPressed: () => context.read<DownloadBloc>().add(CancelAudio()),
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
    builder: (c) => AlertDialog(
      backgroundColor: c.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.corner),
      ),
      title: Text(
        (number == null ? LocaleKeys.removeVoice : LocaleKeys.removeSurah).tr(
          context: c,
        ),
      ),
      content: Text([recordingName(voice), ?title].join('\n')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(LocaleKeys.close.tr(context: c)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: c.colors.error,
            foregroundColor: c.colors.onError,
          ),
          onPressed: () => Navigator.pop(c, true),
          child: Text(LocaleKeys.deleteAudio.tr(context: c)),
        ),
      ],
    ),
  );
  if (confirmed == true && !bloc.isClosed) {
    bloc.add(DeleteAudio(voice.id, surah: number));
  }
}

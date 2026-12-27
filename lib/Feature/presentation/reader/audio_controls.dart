part of 'controls.dart';

class AudioControls extends StatelessWidget {
  const AudioControls({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.read<QuranAudioBloc>();
    // Word updates only affect the text on the page.
    final a = context.select(
      (QuranAudioBloc b) => b.state.copyWith(word: null),
    );
    final reader = context.watch<QuranReaderBloc>().state;
    final download = context.select(
      (DownloadBloc b) => (job: b.state.busy, error: b.state.failure),
    );
    final refs = reader.current?.refs;
    final track = a.recording;
    final voice = track?.voice ?? reader.position.voice;
    final loading = a.status == Playback.loading;
    final playing = a.status == Playback.playing;
    final expanded = track != null || loading && a.queue.isNotEmpty;
    final ref =
        track?.ref ?? (a.queue.isNotEmpty && loading ? a.queue[a.index] : null);
    void choose() => showChoices(context, Menu.voice);
    void play() {
      if (track != null && a.status != Playback.failed) {
        audio.add(PauseResume());
      } else if (voice == null) {
        choose();
      } else if (refs != null) {
        playVerse(context, voice);
      }
    }

    final button = loading
        ? const AlFrurqanLoader(size: R.playSize)
        : IconButton.filled(
            tooltip:
                (playing
                        ? LocaleKeys.pause
                        : a.status == Playback.paused
                        ? LocaleKeys.resume
                        : LocaleKeys.play)
                    .tr(context: context),
            onPressed: track == null && refs == null ? null : play,
            style: IconButton.styleFrom(
              backgroundColor: context.colors.primary,
              foregroundColor: context.colors.onPrimary,
              fixedSize: const Size.square(R.playSize),
              shape: const CircleBorder(),
            ),
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: R.xxl,
              color: context.colors.onPrimary,
            ),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: R.s, vertical: R.s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (a.error != null)
            Text(
              a.error!.labelKey.tr(context: context),
              style: TextStyle(color: context.colors.error),
            ),
          Row(
            children: [
              if (!expanded) ...[button, const SizedBox(width: R.m)],
              if (expanded) ...[
                const _Headphones(),
                const SizedBox(width: R.s),
              ],
              Expanded(
                child: Tooltip(
                  message: LocaleKeys.chooseVoice.tr(context: context),
                  child: InkWell(
                    onTap: refs == null ? null : choose,
                    borderRadius: BorderRadius.circular(R.radius),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: R.touch),
                      child: Row(
                        mainAxisAlignment: expanded
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Text(
                              voice != null
                                  ? context.voiceLabel(voice)
                                  : LocaleKeys.chooseVoice.tr(context: context),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.onSurface,
                                  ),
                            ),
                          ),
                          const SizedBox(width: R.xs),
                          Icon(
                            Icons.expand_more_rounded,
                            size: R.body,
                            color: context.colors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (!expanded) ...[
                const SizedBox(width: R.s),
                if (download.job is! SaveSurah) const _Headphones(),
              ],
              if (ref != null) ...[
                const SizedBox(width: R.s),
                DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: context.colors.primary.withAlpha(22),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: R.m,
                      vertical: R.xs,
                    ),
                    child: Text(
                      ref.key,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: context.colors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: R.s),
              ],
              if (download.job case final SaveSurah job)
                AudioDownloadRing(job: job)
              else if (ref != null)
                _SaveButton(
                  track: track,
                  chapter: reader.chapters
                      .where((c) => c.number == ref.surah)
                      .firstOrNull,
                ),
            ],
          ),
          if (download.error case final error?)
            Text(
              error.labelKey.tr(context: context),
              style: TextStyle(color: context.colors.error),
            ),
          if (expanded) ...[
            if (track != null)
              PlaybackSlider(key: ValueKey(track.ref))
            else
              const SizedBox(height: R.touch),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                SizedBox.square(
                  dimension: R.playSize,
                  child: Center(
                    child: Semantics(
                      toggled: a.repeat,
                      child: Tool(
                        LocaleKeys.repeat,
                        a.repeat
                            ? Icons.repeat_one_on_rounded
                            : Icons.repeat_one_rounded,
                        () => audio.add(Repeat()),
                      ),
                    ),
                  ),
                ),
                Tool(
                  LocaleKeys.previousVerse,
                  Icons.skip_previous_rounded,
                  track != null && a.index > 0
                      ? () => audio.add(
                          Listen(
                            a.queue,
                            track.voice,
                            a.index - 1,
                            page: a.page,
                          ),
                        )
                      : null,
                ),
                button,
                Tool(
                  LocaleKeys.nextVerse,
                  Icons.skip_next_rounded,
                  track != null && a.index + 1 < a.queue.length
                      ? () => audio.add(
                          Listen(
                            a.queue,
                            track.voice,
                            a.index + 1,
                            page: a.page,
                          ),
                        )
                      : null,
                ),
                SizedBox(
                  width: R.playSize,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size.square(R.touch),
                    ),
                    onPressed: () => audio.add(
                      Speed(
                        R.speeds[(R.speeds.indexOf(a.speed) + 1) %
                            R.speeds.length],
                      ),
                    ),
                    child: FittedBox(
                      child: Text(
                        '${a.speed}×',
                        semanticsLabel:
                            '${LocaleKeys.speed.tr(context: context)} ${a.speed}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class PlaybackSlider extends HookWidget {
  const PlaybackSlider({super.key});
  static String _time(Duration time) =>
      '${time.inMinutes}:${time.inSeconds.remainder(60).toString().padLeft(2, "0")}';
  @override
  Widget build(BuildContext context) {
    final audio = context.read<QuranAudioBloc>();
    final time = useStream(audio.player.position).data ?? Duration.zero;
    final duration = audio.player.duration;
    if (duration == null || duration <= Duration.zero) {
      return const SizedBox(height: R.touch);
    }
    final elapsed = Duration(
      milliseconds: time.inMilliseconds.clamp(0, duration.inMilliseconds),
    );
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.paper.label,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Row(
      children: [
        Text(_time(elapsed), style: style),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: R.trackHeight,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: R.thumb,
              ),
              inactiveTrackColor: context.colors.outline,
              activeTrackColor: context.colors.primary,
            ),
            child: Semantics(
              label: LocaleKeys.seek.tr(context: context),
              child: Slider(
                value: elapsed.inMilliseconds.toDouble(),
                max: duration.inMilliseconds.toDouble(),
                onChanged: (value) =>
                    audio.add(Seek(Duration(milliseconds: value.round()))),
              ),
            ),
          ),
        ),
        Text(_time(duration), style: style),
      ],
    );
  }
}

class _Headphones extends StatelessWidget {
  const _Headphones();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: R.radius,
      backgroundColor: context.colors.primary.withAlpha(22),
      child: Icon(Icons.headphones_rounded, color: context.colors.primary),
    ),
  );
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.track, required this.chapter});
  final Recording? track;
  final Chapter? chapter;

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<DownloadBloc>();
    final voice = track?.voice;
    final surah = chapter;
    final saved =
        voice != null &&
        surah != null &&
        bloc.state.copies[(voice: voice.id, surah: surah.number)]?.count ==
            surah.count;
    return Tool(
      saved ? LocaleKeys.saved : LocaleKeys.download,
      saved ? Icons.download_done_rounded : Icons.file_download_outlined,
      saved || voice == null || surah == null || bloc.state.busy != null
          ? null
          : () => bloc.add(SaveSurah(voice, surah)),
    );
  }
}

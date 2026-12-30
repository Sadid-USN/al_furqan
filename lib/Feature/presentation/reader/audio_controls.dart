part of 'controls.dart';

class AudioControls extends StatelessWidget {
  const AudioControls({super.key, required this.parallel, required this.flip});
  final Widget parallel, flip;

  @override
  Widget build(BuildContext context) {
    final audio = context.read<QuranAudioBloc>();
    // Word updates only affect the text on the page.
    final a = context.select(
      (QuranAudioBloc b) => b.state.copyWith(word: null),
    );
    final reader = context.watch<QuranReaderBloc>().state;
    final download = context.select((DownloadBloc b) => b.state.busy);
    final refs = reader.current?.refs;
    final track = a.recording;
    final voice = track?.voice ?? reader.position.voice;
    final loading = a.status == Playback.loading;
    final playing = a.status == Playback.playing;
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
        ? const WoodLoader(icon: Icons.play_arrow_rounded)
        : IconButton(
            tooltip:
                (playing
                        ? LocaleKeys.pause
                        : a.status == Playback.paused
                        ? LocaleKeys.resume
                        : LocaleKeys.play)
                    .tr(context: context),
            onPressed: hapticTap(track == null && refs == null ? null : play),
            style: IconButton.styleFrom(
              minimumSize: const Size.square(R.audioButton),
              fixedSize: const Size.square(R.audioButton),
              tapTargetSize: MaterialTapTargetSize.padded,
              padding: EdgeInsets.zero,
              shape: const CircleBorder(),
            ),
            icon: WoodPlayDisc(
              icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              large: true,
            ),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            parallel,
            if (ref != null || download is SaveSurah)
              SizedBox.square(
                dimension: R.touch,
                child: Center(
                  child: ref == null
                      ? null
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            ref.key,
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: context.colors.woodInk),
                          ),
                        ),
                ),
              ),
            Expanded(child: flip),
            if (download case final SaveSurah job)
              Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: context.colors.copyWith(
                    primary: context.colors.woodInk,
                    onSurface: context.colors.woodInk,
                    outline: context.colors.woodEdge,
                  ),
                ),
                child: AudioDownloadRing(job: job),
              )
            else if (ref != null)
              _SaveButton(
                track: track,
                chapter: reader.chapters
                    .where((c) => c.number == ref.surah)
                    .firstOrNull,
              ),

            Semantics(
              value: voice == null ? null : context.voiceLabel(voice),
              child: Tool(
                LocaleKeys.chooseVoice,
                Icons.headphones_rounded,
                refs == null ? null : choose,
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Semantics(
              toggled: a.repeat,
              child: Tool(
                LocaleKeys.repeat,
                a.repeat
                    ? Icons.repeat_one_on_rounded
                    : Icons.repeat_one_rounded,
                () => audio.add(Repeat()),
              ),
            ),
            Tool(
              LocaleKeys.previousVerse,
              Icons.skip_previous_rounded,
              track != null && a.index > 0
                  ? () => audio.add(
                      Listen(a.queue, track.voice, a.index - 1, page: a.page),
                    )
                  : null,
            ),
            SizedBox.square(
              dimension: R.touch,
              child: Center(child: button),
            ),
            Tool(
              LocaleKeys.nextVerse,
              Icons.skip_next_rounded,
              track != null && a.index + 1 < a.queue.length
                  ? () => audio.add(
                      Listen(a.queue, track.voice, a.index + 1, page: a.page),
                    )
                  : null,
            ),
            _SpeedButton(speed: a.speed),
          ],
        ),
      ],
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.speed});
  final double speed;

  @override
  Widget build(BuildContext context) {
    final next = R.speeds[(R.speeds.indexOf(speed) + 1) % R.speeds.length];
    return Tooltip(
      message: LocaleKeys.speed.tr(context: context),
      child: SizedBox.square(
        dimension: R.touch,
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: context.colors.woodInk,
            padding: EdgeInsets.zero,
            textStyle: Theme.of(context).textTheme.labelMedium,
          ),
          onPressed: hapticTap(
            () => context.read<QuranAudioBloc>().add(Speed(next)),
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text('$speed×')),
        ),
      ),
    );
  }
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

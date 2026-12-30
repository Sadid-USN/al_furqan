import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show SystemSound, SystemSoundType;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'paper.dart';
import 'dictation_bloc.dart';
import 'audio_bloc.dart';
import '../../domain/reader/audio.dart';
import '../../domain/reader/verse_dictation.dart';
import 'reader_bloc.dart';
import 'reader_search_sheet.dart';
import 'verse_search_bloc.dart';
import 'verse_history_bloc.dart';
import 'verse_history_list.dart';
import 'wood_search.dart';
import 'voice_waveform.dart';
import 'wood_surface.dart';

class VerseResults extends HookWidget {
  const VerseResults({super.key, required this.onOpen});
  final ValueChanged<VerseHit> onOpen;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<VerseSearchBloc>().state;
    final bloc = context.read<VerseSearchBloc>();
    final reader = context.watch<QuranReaderBloc>().state;
    final input = useTextEditingController(text: state.query);
    final history = context.read<VerseHistoryBloc>();
    final hasHistory = context.select(
      (VerseHistoryBloc b) =>
          b.state.items.isNotEmpty || b.state.failure != null,
    );

    // Commit completed searches, never every prefix while typing.
    void remember() {
      final search = bloc.state;
      if (!history.isClosed && search.results?.isNotEmpty == true) {
        history.add(RememberQuery(search.query));
      }
    }

    useEffect(() => remember, [bloc, history]);

    final mic = context.read<DictationBloc>();
    final speech = context.watch<DictationBloc>().state;
    useOnAppLifecycleStateChange((_, next) {
      if (next == AppLifecycleState.paused ||
          next == AppLifecycleState.hidden) {
        mic.add(CancelDictation());
      }
    });
    void edit(String q) {
      if (q.trim().isEmpty) remember();
      if (speech.active || speech.failure != null) mic.add(CancelDictation());
      bloc.add(FindVerse(q));
    }

    void search(String query) {
      input.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
      edit(query);
    }

    final idle = VerseHit.awaitingQuery(state.query);
    final hits = state.results;
    final matched = hits?.isNotEmpty == true;
    final message = matched
        ? null
        : switch (speech.failure) {
            DictationFailure.silence => LocaleKeys.retry,
            DictationFailure.unavailable => LocaleKeys.speechUnavailable,
            DictationFailure.cancelled || null =>
              !idle && hits != null && hits.isEmpty
                  ? LocaleKeys.noMatches
                  : null,
          };
    final showResults = !speech.active && message == null && !idle;
    final showHistory =
        state.query.trim().isEmpty && hasHistory && !speech.active;

    useEffect(() {
      if (matched && speech.words == state.query) remember();
      return null;
    }, [state.query, matched, speech.words]);
    final example = reader.current?.refs.firstOrNull?.key;
    final hint = [
      LocaleKeys.language_arabic.tr(context: context),
      if (example != null) '\u2066$example\u2069',
    ].join(' · ');
    return BlocListener<DictationBloc, DictationState>(
      listener: (c, s) {
        if (!bloc.state.verses) return;
        // iOS plays the bundled listening cue through speech_to_text.
        if (s.phase == MicPhase.listening &&
            defaultTargetPlatform == TargetPlatform.android) {
          SystemSound.play(SystemSoundType.click);
        }
        if (s.phase == MicPhase.starting) remember();
        if (s.words case final words?) search(words);
      },
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Directionality(
              textDirection: TextDirection.rtl,
              child: WoodSearchInput(
                hint: hint,
                animatedCaret: true,
                input: input,
                onChanged: edit,
                onSubmit: !speech.active && matched
                    ? () {
                        remember();
                        if (hits!.length == 1) onOpen(hits.single);
                      }
                    : null,
              ),
            ),
            Expanded(
              child: showHistory
                  ? _PastSearches(
                      message: message,
                      onSearch: (query) {
                        FocusScope.of(context).unfocus();
                        search(query);
                        history.add(RememberQuery(query));
                      },
                    )
                  : !showResults
                  ? _VoicePanel(message: speech.active ? null : message)
                  : hits == null
                  ? LoadStatus(
                      loader: const WoodLoader(),
                      error: state.error,
                      retry: () => bloc.add(ChooseSearch(true)),
                    )
                  : ListView.builder(
                      key: PageStorageKey(state.query),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(horizontal: R.m),
                      itemCount: hits.length,
                      itemBuilder: (context, i) {
                        final hit = hits[i];
                        final chapter = reader.chapters
                            .where((c) => c.number == hit.ref.surah)
                            .firstOrNull;
                        return ReaderSearchRow(
                          active: hit.page == reader.position.page,
                          onTap: () => onOpen(hit),
                          badge: Padding(
                            padding: const EdgeInsets.all(R.xs),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                hit.ref.key,
                                textDirection: TextDirection.ltr,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: hit.page == reader.position.page
                                          ? context.colors.onPrimary
                                          : context.colors.primary,
                                    ),
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                [
                                  if (chapter != null) chapter.english,
                                  '${LocaleKeys.pageShort.tr(context: context)} ${hit.page}',
                                ].join(' · '),
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(color: context.colors.primary),
                              ),
                              Text(
                                hit.text,
                                textDirection: TextDirection.rtl,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(height: R.lineHeight),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (showResults)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: R.xs),
                child: _Microphone(),
              ),
            if (showResults && speech.failure == DictationFailure.unavailable)
              Text(
                LocaleKeys.speechUnavailable.tr(context: context),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

class _PastSearches extends StatelessWidget {
  const _PastSearches({required this.message, required this.onSearch});
  final String? message;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // Leave the microphone centred unless the keyboard leaves room for
        // fewer than two recent searches above it.
        final half = (box.maxHeight - R.waveMic) / 2;
        final top = half.clamp(R.touch * 3, double.infinity);
        return Column(
          children: [
            Flexible(
              child: SizedBox(
                height: top,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: VerseHistoryList(onSearch: onSearch),
                ),
              ),
            ),
            const _Microphone(),
            if (message case final label?)
              Flexible(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(R.m),
                    child: Text(
                      label.tr(context: context),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VoicePanel extends StatelessWidget {
  const _VoicePanel({required this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final mic = context.watch<DictationBloc>();
    return LayoutBuilder(
      builder: (context, box) {
        final space = (box.maxHeight - R.waveMic) / 2;
        return Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            if (mic.state.active)
              Center(
                child: VoiceWaveform(
                  levels: mic.levels,
                  listening: mic.state.phase == MicPhase.listening,
                ),
              ),
            SingleChildScrollView(
              child: Column(
                children: [
                  if (space > 0) SizedBox(height: space),
                  const _Microphone(),
                  if (message case final key?)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.all(R.m),
                        child: Text(
                          key.tr(context: context),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Microphone extends StatelessWidget {
  const _Microphone();
  @override
  Widget build(BuildContext context) {
    final mic = context.watch<DictationBloc>();
    final phase = mic.state.phase;
    final active = mic.state.active;
    final audio = context.read<QuranAudioBloc>();
    final loading = context.select(
      (QuranAudioBloc b) => b.state.status == Playback.loading,
    );
    final label = switch (phase) {
      MicPhase.idle => LocaleKeys.voiceSearchVerse,
      MicPhase.listening => LocaleKeys.finishVoice,
      MicPhase.starting => LocaleKeys.cancelButton,
      MicPhase.finishing => LocaleKeys.loading,
    };
    final press = hapticTap(
      phase == MicPhase.finishing || loading && !active
          ? null
          : () {
              if (!active) {
                FocusScope.of(context).unfocus();
                if (audio.state.status == Playback.playing) {
                  audio.add(PauseForVoice());
                }
              }
              mic.add(ToggleMic());
            },
    );
    return VoiceMicDisc(
      child: IconButton(
        tooltip: label.tr(context: context),
        icon: phase == MicPhase.listening
            ? const _RecordingMic()
            : const Icon(Icons.mic_rounded),
        color: context.colors.woodInk,
        iconSize: R.xxl,
        onPressed: press,
      ),
    );
  }
}

class _RecordingMic extends HookWidget {
  const _RecordingMic();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pulse = useAnimationController(duration: R.micPulse);
    useEffect(() {
      if (!reduced) pulse.repeat(reverse: true);
      return () => pulse.stop();
    }, [pulse, reduced]);
    if (reduced) return Icon(Icons.mic_rounded, color: colors.recordingInk);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: pulse,
        child: const Icon(Icons.mic_rounded),
        builder: (context, child) {
          final fill = Curves.easeInOutSine.transform(pulse.value);
          // Move a soft colour boundary through the glyph, leaving the wood untouched.
          final gradient = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [colors.recordingInk, colors.woodInk],
          );
          return ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => gradient.createShader(
              bounds.shift(Offset(0, bounds.height * (1 - 2 * fill))),
            ),
            child: child,
          );
        },
      ),
    );
  }
}

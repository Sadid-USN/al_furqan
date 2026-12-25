import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'audio_bloc.dart';
import 'reader_bloc.dart';
import 'paper.dart';

Future<void> showChoices(
  BuildContext context,
  Menu type, {
  ValueChanged<int>? go,
}) async {
  final bloc = context.read<QuranReaderBloc>();
  bloc
    ..add(const Pin(true))
    ..add(Browse(type));
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: R.sheet,
        child: ChoiceSheet(type: type, go: go),
      ),
    );
  } finally {
    if (!bloc.isClosed) bloc.add(const Pin(false));
  }
}

class ChoiceSheet extends StatelessWidget {
  const ChoiceSheet({super.key, required this.type, this.go});
  final Menu type;
  final ValueChanged<int>? go;
  @override
  Widget build(BuildContext context) {
    final b = context.watch<QuranReaderBloc>();
    final s = b.state;
    final audio = context.read<QuranAudioBloc>();
    final list = s.filtered;
    final isChapters = type == Menu.chapters;
    final isVoice = type == Menu.voice;
    final count = isChapters
        ? list.length
        : isVoice
        ? s.voices.length
        : s.editions.length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(R.l),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.t(type.name),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: context.t('close'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (isChapters) ...[
              TextField(
                decoration: InputDecoration(
                  hintText: context.t('search'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (q) => b.add(Lookup(q)),
              ),
              if (s.position.marks.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Text(context.t('marks')),
                      for (final n in (s.position.marks.toList()..sort()))
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            go!(n);
                          },
                          child: Text('$n'),
                        ),
                    ],
                  ),
                ),
            ] else if (!isVoice)
              Text(context.t('downloadText')),
            Expanded(
              child: s.browsing || s.menu != type || s.menuError != null
                  ? LoadStatus(
                      error: s.menuError,
                      retry: () => b.add(Browse(type)),
                    )
                  : count == 0
                  ? Center(child: Text(context.t('empty')))
                  : ListView.builder(
                      itemCount: count,
                      itemBuilder: (c, i) {
                        if (isChapters) {
                          final chapter = list[i];
                          return ListTile(
                            leading: Text('${chapter.number}'),
                            title: Text('${chapter.name} · ${chapter.english}'),
                            subtitle: Text(chapter.meaning),
                            trailing: Text('${chapter.start}'),
                            onTap: () {
                              Navigator.pop(context);
                              go!(chapter.start);
                            },
                          );
                        }
                        if (isVoice) {
                          final voice = s.voices[i];
                          return ListTile(
                            title: Text(voice.name),
                            selected: voice == s.position.voice,
                            onTap: () {
                              b.add(SelectVoice(voice));
                              Navigator.pop(context);
                              if (s.current != null) {
                                audio.add(Listen(s.current!.refs, voice, 0));
                              }
                            },
                          );
                        }
                        final edition = s.editions[i];
                        return ListTile(
                          title: Text(edition.name),
                          subtitle: edition.language.isEmpty
                              ? null
                              : Text(edition.language),
                          trailing: Icon(
                            Icons.download_outlined,
                            semanticLabel: context.t('choose'),
                          ),
                          selected: edition == s.position.edition,
                          onTap: () {
                            b.add(SelectEdition(edition));
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
            if (isChapters)
              Text(
                context.t('credit'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

class JumpDialog extends HookWidget {
  const JumpDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final input = useTextEditingController();
    final form = useMemoized(GlobalKey<FormState>.new);
    void submit() {
      if (form.currentState!.validate()) {
        Navigator.pop(context, int.parse(input.text));
      }
    }

    return AlertDialog(
      title: Text(context.t('position')),
      content: Form(
        key: form,
        child: TextFormField(
          controller: input,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: '${Mushaf.first} – ${Mushaf.last}',
          ),
          validator: (s) => Mushaf.valid(int.tryParse(s ?? '') ?? 0)
              ? null
              : '${Mushaf.first} – ${Mushaf.last}',
          onFieldSubmitted: (_) => submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.t('close')),
        ),
        FilledButton(onPressed: submit, child: Text(context.t('go'))),
      ],
    );
  }
}

class ReaderControls extends StatelessWidget {
  const ReaderControls({super.key, required this.go});
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    final b = context.watch<QuranReaderBloc>();
    final state = b.state;
    final p = state.position;
    final leaf = state.current;
    final refs = leaf?.refs ?? <Verse>[];
    final titles = state.chapters.isEmpty
        ? ''
        : refs.map((v) => state.chapters[v.surah - 1].name).toSet().join(' · ');
    final juz = [
      if (leaf != null && leaf.juz.isNotEmpty)
        "${context.t('juz')} ${leaf.juz.join('–')}",
      if (leaf != null && leaf.hizb.isNotEmpty)
        "${context.t('hizb')} ${leaf.hizb.join('–')}",
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.all(R.s),
      child: Column(
        children: [
          Panel(
            child: Row(
              children: [
                Tool(
                  'chapters',
                  Icons.menu_book_outlined,
                  () => showChoices(context, Menu.chapters, go: go),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titles,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                      ),
                      if (juz.isNotEmpty)
                        Text(
                          juz,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                    ],
                  ),
                ),
                Tool(
                  'theme',
                  p.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  () => b.add(ToggleTheme()),
                ),
                Tool(
                  'bookmark',
                  p.marks.contains(p.page)
                      ? Icons.bookmark
                      : Icons.bookmark_outline,
                  () => b.add(Mark()),
                ),
              ],
            ),
          ),
          const Spacer(),
          Flexible(
            flex: 4,
            fit: FlexFit.loose,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Panel(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AudioControls(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Tool(
                            'next',
                            Icons.chevron_left,
                            p.page < Mushaf.last ? () => go(p.page + 1) : null,
                          ),
                          Flexible(
                            child: TextButton(
                              onPressed: () async {
                                b.add(const Pin(true));
                                final n = await showDialog<int>(
                                  context: context,
                                  builder: (_) => const JumpDialog(),
                                );
                                if (!context.mounted) return;
                                b.add(const Pin(false));
                                if (n != null) go(n);
                              },
                              child: Text('${context.t('page')} ${p.page}'),
                            ),
                          ),
                          Tool(
                            'prev',
                            Icons.chevron_right,
                            p.page > Mushaf.first ? () => go(p.page - 1) : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    return Listener(
      onPointerDown: (_) => bloc.add(const Pin(true)),
      onPointerUp: (_) => bloc.add(const Pin(false)),
      onPointerCancel: (_) => bloc.add(const Pin(false)),
      child: Material(
        elevation: R.xs,
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.radius),
          side: BorderSide(color: context.colors.outline),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R.radius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.alphaBlend(
                  context.colors.primary.withAlpha(35),
                  context.colors.surface,
                ),
                context.colors.surface,
              ],
            ),
          ),
          child: Padding(padding: const EdgeInsets.all(R.xs), child: child),
        ),
      ),
    );
  }
}

class Tool extends StatelessWidget {
  const Tool(this.label, this.icon, this.action, {super.key});
  final String label;
  final IconData icon;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) {
    if (const {'play', 'pause', 'resume'}.contains(label)) {
      return IconButton.filled(
        onPressed: action,
        tooltip: context.t(label),
        icon: Icon(icon),
        style: IconButton.styleFrom(minimumSize: const Size.square(R.touch)),
      );
    }
    return IconButton(
      tooltip: context.t(label),
      onPressed: action,
      icon: Icon(icon),
      color: context.paper.gold,
      constraints: const BoxConstraints(minWidth: R.touch, minHeight: R.touch),
    );
  }
}

class AudioControls extends StatelessWidget {
  const AudioControls({super.key});
  @override
  Widget build(BuildContext context) {
    final audio = context.watch<QuranAudioBloc>();
    final a = audio.state;
    final reader = context.watch<QuranReaderBloc>();
    final p = reader.state.position;
    final refs = reader.state.current?.refs;
    final track = a.recording;
    final playing = a.status == Playback.playing;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (a.error != null)
          Text(
            context.t(a.error!.name),
            style: TextStyle(color: context.colors.error),
          ),
        if (track != null) ...[
          Text(
            '${context.t('credit')} · ${track.voice.name} · ${track.ref.key}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const PlaybackSlider(),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Tool(
                'previousVerse',
                Icons.skip_previous,
                a.index > 0
                    ? () => audio.add(Listen(a.queue, track.voice, a.index - 1))
                    : null,
              ),
              Tool(
                'repeat',
                a.repeat ? Icons.repeat_one_on : Icons.repeat_one,
                () => audio.add(Repeat()),
              ),
              TextButton(
                onPressed: () => audio.add(
                  Speed(
                    R.speeds[(R.speeds.indexOf(a.speed) + 1) % R.speeds.length],
                  ),
                ),
                child: Text(
                  '${a.speed}×',
                  semanticsLabel: '${context.t('speed')} ${a.speed}',
                ),
              ),
              if (a.saving)
                const CircularProgressIndicator()
              else
                Tool(
                  a.saved == track ? 'saved' : 'download',
                  a.saved == track ? Icons.download_done : Icons.download,
                  () => audio.add(SaveAudio()),
                ),
              Tool(
                'nextVerse',
                Icons.skip_next,
                a.index + 1 < a.queue.length
                    ? () => audio.add(Listen(a.queue, track.voice, a.index + 1))
                    : null,
              ),
            ],
          ),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Tool(
              'chooseVoice',
              Icons.headphones,
              refs == null ? null : () => showChoices(context, Menu.voice),
            ),
            if (a.status == Playback.loading)
              const CircularProgressIndicator()
            else
              Tool(
                playing
                    ? 'pause'
                    : track == null
                    ? 'play'
                    : 'resume',
                playing ? Icons.pause : Icons.play_arrow,
                () {
                  if (track != null && a.status != Playback.failed) {
                    audio.add(PauseResume());
                  } else if (p.voice == null) {
                    showChoices(context, Menu.voice);
                  } else if (refs != null) {
                    audio.add(Listen(refs, p.voice!, 0));
                  }
                },
              ),
            Flexible(
              child: TextButton.icon(
                onPressed: refs == null ? null : () => reader.add(Flip()),
                icon: const Icon(Icons.layers_outlined),
                label: Text(context.t(p.back ? 'original' : 'flip')),
              ),
            ),
          ],
        ),
        const Divider(height: R.rule),
      ],
    );
  }
}

class PlaybackSlider extends HookWidget {
  const PlaybackSlider({super.key});
  @override
  Widget build(BuildContext context) {
    final audio = context.read<QuranAudioBloc>();
    final time = useStream(audio.player.position).data ?? Duration.zero;
    final duration = audio.player.duration?.inMilliseconds ?? 0;
    if (duration <= 0) return const SizedBox.shrink();
    return Semantics(
      label: context.t('seek'),
      child: Slider(
        value: time.inMilliseconds.clamp(0, duration).toDouble(),
        max: duration.toDouble(),
        onChanged: (value) =>
            audio.add(Seek(Duration(milliseconds: value.round()))),
      ),
    );
  }
}

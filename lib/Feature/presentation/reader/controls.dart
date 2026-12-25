import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/al_frurqan_loader.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'audio_bloc.dart';
import 'reader_bloc.dart';
import 'failure_label.dart';
import 'voice_sheet.dart';
import 'edition_sheet.dart';
import 'chapter_sheet.dart';
import 'settings_page.dart';

part 'audio_controls.dart';

void playVerse(
  BuildContext context,
  Voice voice, {
  Verse? startAt,
  bool only = false,
}) {
  final leaf = context.read<QuranReaderBloc>().state.current;
  final refs = leaf?.refs;
  if (refs == null || refs.isEmpty) return;
  final index = startAt == null ? 0 : refs.indexOf(startAt);
  if (index < 0) return;
  context.read<QuranAudioBloc>().add(
    only
        ? Listen([refs[index]], voice, 0)
        : Listen(refs, voice, index, page: leaf?.number),
  );
}

Future<void> showChoices(
  BuildContext context,
  Menu type, {
  ValueChanged<int>? go,
  Verse? startAt,
  bool only = false,
}) async {
  final bloc = context.read<QuranReaderBloc>();
  bloc
    ..add(const Pin(true))
    ..add(Browse(type));
  final editions = type == Menu.translation || type == Menu.tafsir;
  try {
    final voice = await showModalBottomSheet<Voice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.paper.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(R.corner)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: type == Menu.chapters
            ? ChapterSheet(go: go!)
            : editions
            ? EditionSheet(type: type)
            : const VoiceSheet(),
      ),
    );
    if (context.mounted && type == Menu.voice && voice != null) {
      bloc.add(SelectVoice(voice));
      playVerse(context, voice, startAt: startAt, only: only);
    }
  } finally {
    if (!bloc.isClosed) bloc.add(const Pin(false));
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
      title: Text(LocaleKeys.position.tr(context: context)),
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
          child: Text(LocaleKeys.close.tr(context: context)),
        ),
        FilledButton(
          onPressed: submit,
          child: Text(LocaleKeys.go.tr(context: context)),
        ),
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
        "${LocaleKeys.juz.tr(context: context)} ${leaf.juz.join('–')}",
      if (leaf != null && leaf.hizb.isNotEmpty)
        "${LocaleKeys.hizb.tr(context: context)} ${leaf.hizb.join('–')}",
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.all(R.s),
      child: Column(
        children: [
          Panel(
            child: Row(
              children: [
                Tool(
                  LocaleKeys.chapters,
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
                  LocaleKeys.settings,
                  Icons.settings_outlined,
                  () => showReaderSettings(context),
                ),
                Tool(
                  LocaleKeys.theme,
                  p.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  () => b.add(ToggleTheme()),
                ),
                Tool(
                  LocaleKeys.bookmark,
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
                      Divider(
                        height: R.rule,
                        color: context.colors.outline,
                        indent: R.m,
                        endIndent: R.m,
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: leaf == null
                                ? null
                                : () => b.add(Flip()),
                            icon: const Icon(Icons.layers_outlined),
                            label: Text(
                              (p.back ? LocaleKeys.original : LocaleKeys.flip)
                                  .tr(context: context),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Tool(
                                LocaleKeys.next,
                                Icons.chevron_left,
                                p.page < Mushaf.last
                                    ? () => go(p.page + 1)
                                    : null,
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
                                  child: Text(
                                    '${LocaleKeys.page.tr(context: context)} ${p.page}',
                                  ),
                                ),
                              ),
                              Tool(
                                LocaleKeys.prev,
                                Icons.chevron_right,
                                p.page > Mushaf.first
                                    ? () => go(p.page - 1)
                                    : null,
                              ),
                            ],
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
                  context.colors.primary.withAlpha(16),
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
    return IconButton(
      tooltip: label.tr(context: context),
      onPressed: action,
      icon: Icon(icon),
      color: context.paper.gold,
      constraints: const BoxConstraints(minWidth: R.touch, minHeight: R.touch),
    );
  }
}

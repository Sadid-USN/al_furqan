import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/al_frurqan_loader.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'voice_names.dart';
import 'audio_bloc.dart';
import 'download_bloc.dart';
import 'reader_bloc.dart';
import 'audio_downloads.dart';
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

Future<T?> _readerSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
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
        child: child,
      ),
    );

Future<Edition?> pickEdition(BuildContext context, Menu type) {
  assert(type == Menu.translation || type == Menu.tafsir);
  context.read<QuranReaderBloc>().add(Browse(type));
  return _readerSheet<Edition>(context, EditionSheet(type: type));
}

Future<void> showChoices(
  BuildContext context,
  Menu type, {
  ValueChanged<int>? go,
  Verse? startAt,
  bool only = false,
}) async {
  final bloc = context.read<QuranReaderBloc>()..add(const Pin(true));
  try {
    if (type == Menu.translation || type == Menu.tafsir) {
      final edition = await pickEdition(context, type);
      if (context.mounted && edition != null) bloc.add(SelectEdition(edition));
      return;
    }
    bloc.add(Browse(type));
    if (type == Menu.chapters) {
      await _readerSheet<void>(context, ChapterSheet(go: go!));
      return;
    }
    final voice = await _readerSheet<Voice>(context, const VoiceSheet());
    if (context.mounted && voice != null) {
      bloc.add(SelectVoice(voice));
      playVerse(context, voice, startAt: startAt, only: only);
    }
  } finally {
    if (!bloc.isClosed) bloc.add(const Pin(false));
  }
}

class JumpDialog extends HookWidget {
  const JumpDialog({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    final input = useTextEditingController.fromValue(
      TextEditingValue(
        text: '$current',
        selection: TextSelection(
          baseOffset: 0,
          extentOffset: '$current'.length,
        ),
      ),
    );
    final form = useMemoized(GlobalKey<FormState>.new);
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final range = LocaleKeys.pageRange.tr(
      context: context,
      args: ['${Mushaf.first}', '${Mushaf.last}'],
    );
    void submit() {
      if (form.currentState!.validate()) {
        Navigator.pop(context, int.parse(input.text));
      }
    }

    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.all(R.l),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outline),
        borderRadius: BorderRadius.circular(R.corner),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: R.dialogWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(R.xl),
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: R.radius,
                      backgroundColor: colors.primary.withAlpha(20),
                      child: Icon(
                        Icons.auto_stories_outlined,
                        color: colors.primary,
                        size: R.icon,
                      ),
                    ),
                    const SizedBox(width: R.m),
                    Expanded(
                      child: Text(
                        LocaleKeys.position.tr(context: context),
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: LocaleKeys.close.tr(context: context),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: R.l),
                TextFormField(
                  controller: input,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.go,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: LocaleKeys.page.tr(context: context),
                    helperText: range,
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                    filled: true,
                    fillColor: colors.primary.withAlpha(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(R.l),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(R.l),
                      borderSide: BorderSide(color: colors.outline),
                    ),
                  ),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (s) =>
                      Mushaf.valid(int.tryParse(s ?? '') ?? 0) ? null : range,
                  onFieldSubmitted: (_) => submit(),
                ),
                const SizedBox(height: R.l),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(R.touch),
                  ),
                  onPressed: submit,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  iconAlignment: IconAlignment.end,
                  label: Text(LocaleKeys.go.tr(context: context)),
                ),
              ],
            ),
          ),
        ),
      ),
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
                  LocaleKeys.theme,
                  p.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  () => b.add(ToggleTheme()),
                ),
                Expanded(
                  child: Tooltip(
                    message: LocaleKeys.chapters.tr(context: context),
                    child: InkWell(
                      onTap: () => showChoices(context, Menu.chapters, go: go),
                      borderRadius: BorderRadius.circular(R.radius),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: R.touch),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    titles.isEmpty
                                        ? LocaleKeys.chapters.tr(
                                            context: context,
                                          )
                                        : titles,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: titles.isEmpty
                                        ? null
                                        : TextDirection.rtl,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                const SizedBox(width: R.xs),
                                Icon(
                                  Icons.expand_more_rounded,
                                  color: context.colors.primary,
                                  size: R.body,
                                ),
                              ],
                            ),
                            if (juz.isNotEmpty)
                              Text(
                                juz,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  selected: state.parallel,
                  child: Tool(
                    state.parallel
                        ? LocaleKeys.returnToMushaf
                        : LocaleKeys.verseByVerse,
                    Icons.translate_rounded,
                    leaf == null || state.flipping
                        ? null
                        : () async {
                            if (state.parallel) {
                              b.add(const ToggleParallel());
                              return;
                            }
                            b.add(const Pin(true));
                            try {
                              final edition = p.edition?.tafsir == false
                                  ? p.edition
                                  : await pickEdition(
                                      context,
                                      Menu.translation,
                                    );
                              if (context.mounted && edition != null) {
                                b.add(ToggleParallel(edition));
                              }
                            } finally {
                              if (!b.isClosed) b.add(const Pin(false));
                            }
                          },
                  ),
                ),
                Tool(
                  LocaleKeys.settings,
                  Icons.settings_outlined,
                  () => showReaderSettings(context),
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
                                      builder: (_) =>
                                          JumpDialog(current: p.page),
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

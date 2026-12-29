import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'wood_surface.dart';
import '../../../core/reader/haptics.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'voice_names.dart';
import 'audio_bloc.dart';
import 'download_bloc.dart';
import 'reader_bloc.dart';
import 'audio_downloads.dart';
import 'voice_sheet.dart';
import 'edition_sheet.dart';
import 'chapter_sheet.dart';
import 'settings_page.dart';

part 'audio_controls.dart';
part 'wood_panel.dart';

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
        : Listen(
            refs,
            voice,
            index,
            page: leaf?.number,
            restore: startAt == null,
          ),
  );
}

Future<T?> _readerSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.woodSheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(R.corner)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: WoodTheme(child: child),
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
  OpenPage? go,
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
      await _readerSheet<void>(
        context,
        LayoutBuilder(
          builder: (_, bounds) => SizedBox(
            height: bounds.constrainHeight(
              (bounds.maxHeight * R.searchSheetHeight).clamp(
                R.compactSheet,
                double.infinity,
              ),
            ),
            child: ChapterSheet(go: go!),
          ),
        ),
      );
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
      backgroundColor: colors.woodSheet,
      clipBehavior: Clip.antiAlias,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(R.l),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.woodEdge),
        borderRadius: BorderRadius.circular(R.corner),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: R.dialogWidth),
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WoodSurface(
                  radius: 0,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      R.l,
                      R.s,
                      R.s,
                      R.s,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: R.radius,
                          backgroundColor: colors.woodSheet,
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
                              fontFamily: R.librarySerif,
                              fontFamilyFallback: R.libraryFallback,
                              color: colors.woodInk,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: LocaleKeys.close.tr(context: context),
                          onPressed: hapticTap(() => Navigator.pop(context)),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(R.l),
                  child: Column(
                    children: [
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
                          fillColor: colors.woodCard,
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
                            Mushaf.valid(int.tryParse(s ?? '') ?? 0)
                            ? null
                            : range,
                        onFieldSubmitted: (_) => submit(),
                      ),
                      const SizedBox(height: R.l),
                      WoodAction(
                        onPressed: submit,
                        icon: Icons.arrow_forward_rounded,
                        label: LocaleKeys.go.tr(context: context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderControlsOverlay extends HookWidget {
  const ReaderControlsOverlay({super.key, required this.go});
  final OpenPage go;

  @override
  Widget build(BuildContext context) {
    final visible = context.select(
      (QuranReaderBloc b) => b.state.panels && !b.state.flipping,
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    final controller = useAnimationController(
      duration: R.panelIn,
      reverseDuration: R.panelOut,
    );
    useEffect(() {
      if (reduced) {
        controller.value = visible ? 1 : 0;
      } else if (visible) {
        controller.forward();
      } else {
        controller.reverse();
      }
      return null;
    }, [visible, reduced]);
    final dismissed = useListenableSelector(
      controller,
      () => controller.isDismissed,
    );
    if (!visible && dismissed) return const SizedBox.shrink();

    // Reversing the same curve gives a small lift before the panels leave.
    final bounce = controller.drive(CurveTween(curve: Curves.easeOutBack));
    final opacity = controller.drive(
      CurveTween(
        curve: const Interval(0, R.panelFadeEnd, curve: Curves.easeOut),
      ),
    );
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: FadeTransition(
          opacity: opacity,
          child: ReaderControls(go: go, bounce: bounce),
        ),
      ),
    );
  }
}

class ReaderControls extends StatelessWidget {
  const ReaderControls({super.key, required this.go, required this.bounce});
  final Animation<double> bounce;
  final OpenPage go;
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
          SlideTransition(
            position: bounce.drive(
              Tween(begin: const Offset(0, -R.panelTravel), end: Offset.zero),
            ),
            child: Panel(
              child: Row(
                children: [
                  Tool(
                    LocaleKeys.theme,
                    p.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    () => b.add(ToggleTheme()),
                  ),
                  const _WoodDivider(),
                  _PageActions(go: go, page: p.page),
                  const _WoodDivider(),
                  Expanded(
                    child: Tooltip(
                      message: LocaleKeys.chapters.tr(context: context),
                      child: InkWell(
                        onTap: hapticTap(
                          () => showChoices(context, Menu.chapters, go: go),
                        ),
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
                                          .titleMedium
                                          ?.copyWith(
                                            color: context.colors.woodInk,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: R.xs),
                                  Icon(
                                    Icons.expand_more_rounded,
                                    color: context.colors.woodInk,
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
                                      ?.copyWith(color: context.colors.woodInk),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const _WoodDivider(),
                  Tool(
                    LocaleKeys.settings,
                    Icons.settings_outlined,
                    () => showReaderSettings(context),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Flexible(
            flex: 4,
            fit: FlexFit.loose,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SlideTransition(
                position: bounce.drive(
                  Tween(
                    begin: const Offset(0, R.panelTravel),
                    end: Offset.zero,
                  ),
                ),
                child: Panel(
                  child: SingleChildScrollView(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: R.xs),
                    child: AudioControls(
                      parallel: Semantics(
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
                      flip: _CompactAction(
                        label:
                            (p.back
                                    ? LocaleKeys.returnToMushaf
                                    : LocaleKeys.flip)
                                .tr(context: context),
                        onTap: leaf == null ? null : () => b.add(Flip()),
                      ),
                    ),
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

class Tool extends StatelessWidget {
  const Tool(this.label, this.icon, this.action, {super.key});
  final String label;
  final IconData icon;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label.tr(context: context),
      onPressed: hapticTap(action),
      icon: Icon(icon),
      color: context.colors.woodInk,
      constraints: const BoxConstraints(minWidth: R.touch, minHeight: R.touch),
    );
  }
}

class _PageActions extends StatelessWidget {
  const _PageActions({required this.go, required this.page});
  final ValueChanged<int> go;
  final int page;

  Future<void> _jump(BuildContext context) async {
    final bloc = context.read<QuranReaderBloc>()..add(const Pin(true));
    try {
      final number = await showDialog<int>(
        context: context,
        builder: (_) => WoodTheme(child: JumpDialog(current: page)),
      );
      if (context.mounted && number != null) go(number);
    } finally {
      if (!bloc.isClosed) bloc.add(const Pin(false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = '${LocaleKeys.page.tr(context: context)} $page';
    final wide = MediaQuery.sizeOf(context).width >= R.toolbarWide;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tool(
          LocaleKeys.next,
          Icons.chevron_left,
          page < Mushaf.last ? () => go(page + 1) : null,
        ),
        SizedBox(
          width: wide ? R.pageLabelWidth : R.touch,
          child: _CompactAction(
            label: wide ? label : '$page',
            tooltip: label,
            fitLabel: true,
            onTap: () => _jump(context),
          ),
        ),
        Tool(
          LocaleKeys.prev,
          Icons.chevron_right,
          page > Mushaf.first ? () => go(page - 1) : null,
        ),
      ],
    );
  }
}

class _CompactAction extends StatelessWidget {
  const _CompactAction({
    required this.label,
    required this.onTap,
    this.tooltip,
    this.fitLabel = false,
  });
  final bool fitLabel;
  final String label;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: context.colors.woodInk, fontWeight: FontWeight.w600);
    return Tooltip(
      message: tooltip ?? label,
      child: InkWell(
        onTap: hapticTap(onTap),
        borderRadius: BorderRadius.circular(R.radius),
        child: SizedBox(
          height: R.touch,
          child: Center(
            child: _WoodInset(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: R.s,
                  vertical: R.xs,
                ),
                child: fitLabel
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, style: style, maxLines: 1),
                      )
                    : Text(
                        label,
                        style: style,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

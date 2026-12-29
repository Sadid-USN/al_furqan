import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'controls.dart';
import 'failure_label.dart';
import 'paper.dart' show LoadStatus, VerseNote;
import 'verse_notes_bloc.dart';
import 'verse_share.dart';
import 'reader_bloc.dart';
import 'wood_surface.dart';

final class SelectVerse {
  const SelectVerse(this.ref);
  final Verse? ref;
}

class VerseSelectionBloc extends Bloc<SelectVerse, Verse?> {
  VerseSelectionBloc() : super(null) {
    on<SelectVerse>((event, emit) => emit(event.ref));
  }
}

enum VerseAction { fromHere, only }

class VerseSelectionDialog extends StatelessWidget {
  const VerseSelectionDialog({
    super.key,
    required this.ref,
    required this.anchor,
  });
  final Verse ref;
  final Rect anchor;

  static Future<void> open(BuildContext context, Verse ref, Rect anchor) async {
    final selection = context.read<VerseSelectionBloc>();
    final reader = context.read<QuranReaderBloc>();
    final page = reader.state.current;
    if (selection.state != null ||
        page == null ||
        !page.refs.contains(ref) ||
        reader.state.flipping ||
        reader.state.position.back) {
      return;
    }
    final chapter = reader.state.chapters
        .where((c) => c.number == ref.surah)
        .firstOrNull;
    selection.add(SelectVerse(ref));
    reader.add(const Pin(true));
    try {
      final action = await showDialog<VerseAction>(
        context: context,
        useSafeArea: false,
        barrierColor: context.colors.shadow.withAlpha(12),
        builder: (_) => BlocProvider(
          create: (_) => VerseNotesBloc(reader.repo)
            ..add(ReadVerseNotes(chapter, ref, reader.state.position.edition)),
          child: WoodTheme(
            child: VerseSelectionDialog(ref: ref, anchor: anchor),
          ),
        ),
      );
      if (!context.mounted ||
          action == null ||
          reader.state.current?.number != page.number) {
        return;
      }
      final voice = reader.state.position.voice;
      final only = action == VerseAction.only;
      if (voice == null) {
        await showChoices(context, Menu.voice, startAt: ref, only: only);
      } else {
        playVerse(context, voice, startAt: ref, only: only);
      }
    } finally {
      if (!selection.isClosed) selection.add(const SelectVerse(null));
      if (!reader.isClosed) reader.add(const Pin(false));
    }
  }

  Future<void> _read(BuildContext context) async {
    final bloc = context.read<VerseNotesBloc>();
    DownloadVerseNote? download;
    if (bloc.state!.items.isEmpty) {
      final edition = await pickEdition(context, Menu.tafsir);
      if (!context.mounted || edition == null) return;
      download = DownloadVerseNote(ref, edition);
      bloc.add(download);
    }
    await showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: WoodTheme(
          child: _VerseReading(ref: ref, download: download),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final notes = context.watch<VerseNotesBloc>().state;
    final padding = MediaQuery.paddingOf(context);
    return CustomSingleChildLayout(
      delegate: _VersePlacement(anchor, padding),
      child: Material(
        color: colors.woodBase,
        elevation: R.s,
        shadowColor: colors.shadow.withAlpha(90),
        shape: StadiumBorder(side: BorderSide(color: colors.outline)),
        clipBehavior: Clip.antiAlias,
        child: WoodSurface(
          radius: R.corner,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: R.s,
              vertical: R.xs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: R.s),
                    child: Text(
                      ref.key,
                      semanticsLabel: LocaleKeys.selectedVerse.tr(
                        context: context,
                        args: [ref.key],
                      ),
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                    ),
                    tooltip: LocaleKeys.playFromVerse.tr(context: context),
                    onPressed: hapticTap(
                      () => Navigator.pop(context, VerseAction.fromHere),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                  IconButton(
                    tooltip: LocaleKeys.playOnlyVerse.tr(context: context),
                    color: colors.primary,
                    onPressed: hapticTap(
                      () => Navigator.pop(context, VerseAction.only),
                    ),
                    icon: const Icon(Icons.looks_one_outlined),
                  ),
                  IconButton(
                    color: colors.primary,
                    tooltip: LocaleKeys.tafsir.tr(context: context),
                    icon: const Icon(Icons.menu_book_rounded),
                    onPressed: hapticTap(
                      notes == null || notes.busy ? null : () => _read(context),
                    ),
                  ),
                  if (notes?.error case final failure?)
                    Tooltip(
                      message: failure.labelKey.tr(context: context),
                      child: Icon(
                        Icons.error_outline,
                        color: colors.error,
                        size: R.icon,
                      ),
                    ),
                  IconButton(
                    tooltip: LocaleKeys.shareVerse.tr(context: context),
                    color: colors.primary,
                    onPressed: hapticTap(
                      () => VerseShareDialog.open(context, ref),
                    ),
                    icon: const Icon(Icons.ios_share_rounded, size: R.icon),
                  ),
                  IconButton(
                    tooltip: LocaleKeys.close.tr(context: context),
                    color: colors.onSurfaceVariant,
                    onPressed: hapticTap(() => Navigator.pop(context)),
                    icon: const Icon(Icons.close_rounded, size: R.icon),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersePlacement extends SingleChildLayoutDelegate {
  const _VersePlacement(this.anchor, this.padding);
  final Rect anchor;
  final EdgeInsets padding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.deflate(padding + const EdgeInsets.all(R.s)).loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final top = padding.top + R.s;
    final bottom = size.height - padding.bottom - R.s;
    final above = anchor.top - R.s - childSize.height;
    final below = anchor.bottom + R.s;
    final y =
        above >= top ||
            anchor.top - top > bottom - anchor.bottom &&
                below + childSize.height > bottom
        ? above
        : below;
    return Offset(
      padding.left + (size.width - padding.horizontal - childSize.width) / 2,
      y.clamp(top, bottom - childSize.height).toDouble(),
    );
  }

  @override
  bool shouldRelayout(_VersePlacement old) =>
      old.anchor != anchor || old.padding != padding;
}

class _VerseReading extends StatelessWidget {
  const _VerseReading({required this.ref, required this.download});
  final Verse ref;
  final DownloadVerseNote? download;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final notes = context.watch<VerseNotesBloc>().state!;
    final items = notes.items;
    const title = LocaleKeys.tafsir;
    return Dialog(
      backgroundColor: context.paper.page,
      insetPadding: const EdgeInsets.all(R.l),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.corner),
        side: BorderSide(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(R.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SizedBox(width: R.s),
                Expanded(
                  child: Text(
                    title.tr(context: context),
                    style: text.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: LocaleKeys.close.tr(context: context),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: hapticTap(() => Navigator.pop(context)),
                ),
              ],
            ),
            if (items.isEmpty)
              Flexible(
                child: SizedBox(
                  height: R.loaderSize + R.xxl,
                  child: LoadStatus(
                    loader: const WoodLoader(),
                    error: notes.error,
                    retry: () => context.read<VerseNotesBloc>().add(download!),
                  ),
                ),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final note in items) ...[
                        Divider(color: colors.outline),
                        Padding(
                          padding: const EdgeInsets.all(R.s),
                          child: Text(
                            '${note.edition.name} · ${context.language(note.edition.language)}',
                            style: text.titleSmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ),
                        VerseNote(
                          item: (ref: ref, text: note.text, continues: false),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'failure_label.dart';
import 'reader_bloc.dart';
import 'verse_card.dart';
import 'verse_notes_bloc.dart';
import 'wood_surface.dart';

enum _Content { arabic, translation, both }

sealed class _Event {}

final class _Load extends _Event {}

final class _Choose extends _Event {
  _Choose({this.tone, this.content, this.book});
  final CardTone? tone;
  final _Content? content;
  final VerseNoteData? book;
}

final class _Share extends _Event {
  _Share(this.origin);
  final Rect origin;
}

class _CardState {
  const _CardState(
    this.tone, {
    this.content = _Content.arabic,
    this.book,
    this.books = const [],
    this.card,
    this.busy = false,
    this.failure,
    this.failed = false,
    this.canCombine = false,
  });
  final CardTone tone;
  final _Content content;
  final VerseNoteData? book;
  final List<VerseNoteData> books;
  final VerseCard? card;
  final bool busy, failed, canCombine;
  final Failure? failure;

  _CardState sharing({bool busy = false, bool failed = false}) => _CardState(
    tone,
    content: content,
    book: book,
    books: books,
    card: card,
    canCombine: canCombine,
    busy: busy,
    failed: failed,
  );
}

class _CardBloc extends Bloc<_Event, _CardState> {
  _CardBloc(
    QuranReaderBloc reader,
    Leaf page,
    Verse ref,
    String credit,
    CardTone initial,
  ) : super(_CardState(initial)) {
    final chapter = reader.state.chapters
        .where((c) => c.number == ref.surah)
        .firstOrNull;
    final preferred = reader.state.position.edition;
    final caption = [
      if (chapter != null) chapter.transliteration,
      ref.key,
    ].join('  ·  ');
    var original = '';
    _CardState preview(
      CardTone tone,
      _Content content,
      VerseNoteData? book, {
      List<VerseNoteData>? books,
    }) {
      VerseCard card(_Content mode) => VerseCard(
        text: mode == _Content.translation ? '' : original,
        translation: mode == _Content.arabic ? null : book?.text,
        author: mode == _Content.arabic ? null : book?.edition.name,
        caption: caption,
        credit: credit,
        mushaf: page.mushaf,
        tone: tone,
      );
      final fits =
          book != null &&
          (book == state.book
              ? state.canCombine
              : card(_Content.both).fitsBoth);
      final mode = content == _Content.both && !fits
          ? _Content.translation
          : content;
      return _CardState(
        tone,
        content: mode,
        book: book,
        books: books ?? state.books,
        card: card(mode),
        canCombine: fits,
      );
    }

    on<_Load>((event, emit) async {
      if (state.busy) return;
      emit(_CardState(state.tone, busy: true));
      try {
        original = await ReadPage(reader.repo).completeVerse(page, ref);
        if (emit.isDone) return;
        final books = <VerseNoteData>[];
        if (chapter != null) {
          try {
            final editions = await reader.repo.downloadedEditions(false);
            for (final edition in editions) {
              if (emit.isDone) return;
              if (edition.tafsir) continue;
              try {
                final text = await reader.repo.downloadedNote(
                  chapter,
                  ref,
                  edition,
                );
                if (text == null || text.trim().isEmpty) continue;
                final selected =
                    preferred?.tafsir == false && preferred?.id == edition.id;
                books.insert(selected ? 0 : books.length, (
                  edition: edition,
                  text: text,
                ));
              } on Failure catch (failure) {
                if (!emit.isDone) addError(failure);
              }
            }
          } on Failure catch (failure) {
            if (!emit.isDone) addError(failure);
          }
        }
        if (!emit.isDone) {
          emit(
            preview(
              state.tone,
              _Content.arabic,
              books.firstOrNull,
              books: List.unmodifiable(books),
            ),
          );
        }
      } on Failure catch (failure) {
        if (emit.isDone) return;
        emit(_CardState(state.tone, failure: failure));
      }
    });
    on<_Choose>((event, emit) {
      if (state.card == null || state.busy) return;
      emit(
        preview(
          event.tone ?? state.tone,
          event.content ?? state.content,
          event.book ?? state.book,
        ),
      );
    });
    on<_Share>((event, emit) async {
      final card = state.card;
      if (card == null || state.busy) return;
      emit(state.sharing(busy: true));
      try {
        final png = await card.png();
        if (emit.isDone) return;
        await SharePlus.instance.share(
          ShareParams(
            text: VerseStoreLinks.forPlatform(defaultTargetPlatform),
            files: [XFile.fromData(png, mimeType: 'image/png')],
            fileNameOverrides: ['Al-Furqan-${ref.surah}-${ref.ayah}.png'],
            sharePositionOrigin: event.origin,
          ),
        );
        if (!emit.isDone) emit(state.sharing());
      } on Exception {
        if (!emit.isDone) emit(state.sharing(failed: true));
      }
    });
    add(_Load());
  }
}

class VerseShareDialog extends StatelessWidget {
  const VerseShareDialog._(this.ref);
  final Verse ref;

  static Future<void> open(BuildContext context, Verse ref) async {
    final reader = context.read<QuranReaderBloc>();
    final page = reader.state.current;
    if (page == null || !page.refs.contains(ref)) return;
    final initial = context.colors.brightness == Brightness.dark
        ? CardTone.dusk
        : CardTone.ivory;
    final credit = LocaleKeys.title.tr(context: context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(duration: R.panelIn, reverseDuration: R.turn),
      builder: (_) => BlocProvider(
        create: (_) => _CardBloc(reader, page, ref, credit, initial),
        child: WoodTheme(child: VerseShareDialog._(ref)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<_CardBloc>();
    final state = bloc.state;
    final card = state.card;
    final colors = context.colors;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(R.touch)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(R.l, R.s, R.l, R.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: R.handle,
                height: R.xs,
                decoration: BoxDecoration(
                  color: colors.outline,
                  borderRadius: BorderRadius.circular(R.xs),
                ),
              ),
              Row(
                children: [
                  const SizedBox(width: R.touch),
                  Expanded(
                    child: Text(
                      LocaleKeys.shareVerse.tr(context: context),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: LocaleKeys.close.tr(context: context),
                    onPressed: hapticTap(() => Navigator.pop(context)),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (card != null) ...[
                IgnorePointer(ignoring: state.busy, child: const _Swatches()),
                const SizedBox(height: R.s),
                _Preview(card),
                const SizedBox(height: R.m),
                IgnorePointer(
                  ignoring: state.busy,
                  child: state.book != null
                      ? const _ContentPicker()
                      : const SizedBox.shrink(),
                ),
              ] else if (state.busy)
                const Padding(
                  padding: EdgeInsets.all(R.xxl),
                  child: WoodLoader(icon: Icons.ios_share_rounded),
                ),
              if (state.failed || state.failure != null)
                Text(
                  (state.failure?.labelKey ?? LocaleKeys.shareError).tr(
                    context: context,
                  ),
                  style: TextStyle(color: colors.error),
                ),
              const SizedBox(height: R.m),
              Builder(
                builder: (button) => FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(R.touch),
                  ),
                  onPressed: hapticTap(
                    state.busy
                        ? null
                        : () {
                            if (card == null) {
                              bloc.add(_Load());
                              return;
                            }
                            final box = button.findRenderObject()! as RenderBox;
                            bloc.add(
                              _Share(box.localToGlobal(Offset.zero) & box.size),
                            );
                          },
                  ),
                  icon: Icon(
                    card == null
                        ? Icons.refresh_rounded
                        : Icons.ios_share_rounded,
                  ),
                  label: Text(
                    (card == null ? LocaleKeys.retry : LocaleKeys.shareImage)
                        .tr(context: context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.card);
  final VerseCard card;
  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : R.turn;
    final maxHeight = MediaQuery.sizeOf(context).height * .51;
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = (maxHeight * VerseCard.width / VerseCard.minimum).clamp(
          0.0,
          bounds.maxWidth,
        );
        return SizedBox(
          width: width,
          child: AnimatedSize(
            duration: duration,
            curve: Curves.easeOutCubic,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: SingleChildScrollView(
                primary: false,
                child: AnimatedSwitcher(
                  duration: duration,
                  child: Semantics(
                    key: ObjectKey(card),
                    label: [
                      card.caption,
                      card.text,
                      ?card.translation,
                      ?card.author,
                    ].join('\n'),
                    child: CustomPaint(
                      painter: card,
                      size: Size(width, width * card.height / VerseCard.width),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches();
  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<_CardBloc>();
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (final tone in CardTone.values)
          Semantics(
            selected: tone == bloc.state.tone,
            child: IconButton(
              iconSize: R.xxl,
              tooltip:
                  '${LocaleKeys.theme.tr(context: context)} ${tone.index + 1}',
              onPressed: hapticTap(() => bloc.add(_Choose(tone: tone))),
              icon: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : R.turn,
                width: R.xxl,
                height: R.xxl,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tone.edge,
                  border: Border.all(
                    color: tone == bloc.state.tone
                        ? context.colors.primary
                        : context.colors.outline,
                    width: tone == bloc.state.tone ? R.woodRing : R.rule,
                  ),
                ),
                child: tone == bloc.state.tone
                    ? Icon(Icons.check_rounded, color: tone.ink, size: R.body)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

class _ContentPicker extends StatelessWidget {
  const _ContentPicker();
  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<_CardBloc>();
    final state = bloc.state;
    final arabic = LocaleKeys.language_arabic.tr(context: context);
    final translation = LocaleKeys.translationTab.tr(context: context);
    final book = state.book!;
    String label(VerseNoteData b) =>
        '${context.language(b.edition.language)} · ${b.edition.name}';
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<_Content>(
            groupValue: state.content,
            backgroundColor: context.colors.onSurface.withValues(alpha: .08),
            thumbColor: context.colors.surface,
            children: {
              _Content.arabic: Text(arabic, textAlign: TextAlign.center),
              _Content.translation: Text(
                translation,
                textAlign: TextAlign.center,
              ),
              if (state.canCombine)
                _Content.both: Tooltip(
                  message: '$arabic + $translation',
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.menu_book_rounded, size: R.body),
                      Icon(Icons.add_rounded, size: R.l),
                      Icon(Icons.translate_rounded, size: R.body),
                    ],
                  ),
                ),
            },
            onValueChanged: (_Content? value) {
              if (value != null) bloc.add(_Choose(content: value));
            },
          ),
        ),
        if (state.content != _Content.arabic)
          if (state.books.length == 1)
            Padding(
              padding: const EdgeInsets.only(top: R.s),
              child: Text(
                label(book),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            DropdownButton<VerseNoteData>(
              value: book,
              isExpanded: true,
              items: [
                for (final b in state.books)
                  DropdownMenuItem(
                    value: b,
                    child: Text(label(b), overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (b) => bloc.add(_Choose(book: b)),
            ),
      ],
    );
  }
}

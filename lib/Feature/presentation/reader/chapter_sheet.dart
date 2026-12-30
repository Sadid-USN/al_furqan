import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'reader_search_sheet.dart';
import 'wood_search.dart';
import 'wood_surface.dart';
import 'reader_bloc.dart';
import 'verse_search_bloc.dart';
import 'verse_results.dart';
import 'dictation_bloc.dart';
import '../../domain/reader/verse_dictation.dart';

typedef OpenPage = void Function(int page, {Verse? verse});

class ChapterSheet extends StatelessWidget {
  const ChapterSheet({super.key, required this.go});
  final OpenPage go;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => VerseSearchBloc(c.read<QuranReaderBloc>().repo),
      child: Column(
        children: [
          const _SearchHeader(),
          Expanded(
            child: BlocSelector<VerseSearchBloc, VerseSearchState, bool>(
              selector: (s) => s.verses,
              builder: (c, verses) {
                final content = verses
                    ? BlocProvider(
                        create: (c) => DictationBloc(c.read<VerseDictation>()),
                        child: BlocListener<VerseSearchBloc, VerseSearchState>(
                          listenWhen: (before, after) =>
                              before.verses && !after.verses,
                          listener: (c, _) =>
                              c.read<DictationBloc>().add(CancelDictation()),
                          child: VerseResults(
                            onOpen: (hit) {
                              Navigator.pop(c);
                              go(hit.page, verse: hit.ref);
                            },
                          ),
                        ),
                      )
                    : _Chapters(go: go);
                if (MediaQuery.disableAnimationsOf(c)) return content;
                return AnimatedSwitcher(
                  duration: R.searchSwitch,
                  switchInCurve: Curves.easeInOut,
                  switchOutCurve: Curves.easeInOut,
                  layoutBuilder: _searchLayout,
                  child: content,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Widget _searchLayout(Widget? current, List<Widget> previous) => Stack(
  fit: StackFit.expand,
  children: [
    for (final child in [...previous, ?current])
      ExcludeFocus(
        key: child.key,
        excluding: child != current,
        child: ExcludeSemantics(
          excluding: child != current,
          child: IgnorePointer(ignoring: child != current, child: child),
        ),
      ),
  ],
);

class _SearchHeader extends StatelessWidget {
  const _SearchHeader();
  @override
  Widget build(BuildContext context) {
    final chapterCount = context.select((QuranReaderBloc bloc) {
      final s = bloc.state;
      return s.browsing || s.menuError != null ? null : s.filtered.length;
    });
    final search = context.watch<VerseSearchBloc>().state;
    final count = search.verses
        ? (VerseHit.awaitingQuery(search.query) ? null : search.results?.length)
        : chapterCount;
    return WoodSearchHeader(
      heading: const Padding(
        padding: EdgeInsets.only(top: R.s, bottom: R.xs),
        child: SearchTabs(),
      ),
      count: count,
    );
  }
}

class SearchTabs extends StatelessWidget {
  const SearchTabs({super.key});

  @override
  Widget build(BuildContext context) {
    final verses = context.select((VerseSearchBloc b) => b.state.verses);
    final colors = context.colors;
    return WoodControl(
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: verses
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              curve: Curves.easeInOutCubic,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : R.searchSwitch,
              child: FractionallySizedBox(
                widthFactor: .5,
                heightFactor: 1,
                child: const WoodControl(
                  key: ValueKey('search-indicator'),
                  accent: true,
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final tab in [false, true])
                Expanded(
                  child: Semantics(
                    selected: tab == verses,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, R.handle),
                        animationDuration:
                            MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : R.searchSwitch,
                        foregroundColor: tab == verses
                            ? colors.woodOnKey
                            : colors.woodInk,
                        textStyle: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(
                              fontFamily: R.librarySerif,
                              fontFamilyFallback: R.libraryFallback,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      onPressed: hapticTap(
                        () => context.read<VerseSearchBloc>().add(
                          ChooseSearch(tab),
                        ),
                      ),
                      child: Text(
                        (tab ? LocaleKeys.verses : LocaleKeys.chapters).tr(
                          context: context,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chapters extends StatelessWidget {
  const _Chapters({required this.go});
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<QuranReaderBloc>().state;
    final chapters = state.filtered;
    final current =
        state.current?.refs.map((ref) => ref.surah).toSet() ?? const <int>{};
    final marks = state.position.marks.toList()..sort();
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    void open(int page) {
      Navigator.pop(context);
      go(page);
    }

    return ReaderSearchSheet(
      menu: Menu.chapters,
      title: LocaleKeys.chapters,
      hint: LocaleKeys.search,
      icon: Icons.menu_book_outlined,
      count: chapters.length,
      onSubmit: () => open(chapters.single.start),
      rows: [
        if (marks.isNotEmpty && state.query.isEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const SizedBox(width: R.xs),
                Icon(
                  Icons.bookmark_outline,
                  color: colors.primary,
                  size: R.body,
                ),
                const SizedBox(width: R.xs),
                Text(
                  LocaleKeys.marks.tr(context: context),
                  style: text.labelLarge,
                ),
                for (final page in marks)
                  TextButton(
                    onPressed: hapticTap(() => open(page)),
                    child: Text('$page'),
                  ),
              ],
            ),
          ),
        for (final chapter in chapters)
          ChapterRow(
            chapter: chapter,
            active: current.contains(chapter.number),
            go: open,
          ),
      ],
    );
  }
}

class ChapterRow extends StatelessWidget {
  const ChapterRow({
    super.key,
    required this.chapter,
    required this.active,
    required this.go,
  });
  final Chapter chapter;
  final bool active;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final subtitle = [
      if (chapter.place case final place?)
        (place == RevelationPlace.makkah
                ? LocaleKeys.makkah
                : LocaleKeys.madinah)
            .tr(context: context),
      context.verseCount(chapter.count),
    ].join(' · ');
    final page =
        '${LocaleKeys.pageShort.tr(context: context)} ${chapter.start}';
    final name = Text(
      chapter.english,
      textDirection: TextDirection.ltr,
      style: text.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: active ? colors.primary : colors.onSurface,
      ),
    );
    final arabic = Text(
      chapter.name,
      textDirection: TextDirection.rtl,
      style: text.titleLarge?.copyWith(color: colors.primary, height: 1.35),
    );
    final detail = text.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontSize: R.folio,
    );
    return ReaderSearchRow(
      active: active,
      onTap: () => go(chapter.start),
      badge: Padding(
        padding: const EdgeInsets.all(R.s),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${chapter.number}',
            style: text.labelLarge?.copyWith(
              color: active ? colors.onPrimary : colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow =
              box.maxWidth <
              MediaQuery.textScalerOf(context).scale(R.compactSheet);
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: R.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [name, arabic],
                ),
                Text('$subtitle · $page', style: detail),
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    name,
                    if (chapter.meaning.isNotEmpty)
                      Text(chapter.meaning, style: text.bodySmall),
                    Text(subtitle, style: detail),
                  ],
                ),
              ),
              const SizedBox(width: R.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    arabic,
                    Text(page, style: detail),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

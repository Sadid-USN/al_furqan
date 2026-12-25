import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'reader_search_sheet.dart';
import 'reader_bloc.dart';

class ChapterSheet extends StatelessWidget {
  const ChapterSheet({super.key, required this.go});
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
                  TextButton(onPressed: () => open(page), child: Text('$page')),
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

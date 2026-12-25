import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/al_frurqan_loader.dart';
import '../../../common/assets.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'reader_bloc.dart';
import 'reader_loader.dart';
import 'failure_label.dart';
import 'audio_bloc.dart';
import 'controls.dart';
import 'ornament.dart';
import 'verse_selection.dart';

class ReaderPaper extends StatelessWidget {
  const ReaderPaper({super.key, required this.number, required this.back});
  final int number;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final leaf = context.select((QuranReaderBloc b) => b.state.pages[number]);
    final error = context.select((QuranReaderBloc b) => b.state.errors[number]);
    final paper = context.paper;
    final folio = TextStyle(
      fontSize: R.folio,
      fontWeight: FontWeight.w600,
      color: paper.label,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [paper.edge, paper.page, paper.edge]),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: R.m, vertical: R.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leaf != null && !back) PageHeading(leaf: leaf, style: folio),
            Expanded(
              child: leaf == null
                  ? LoadStatus(error: error, loader: const ReaderLoader())
                  : back
                  ? ReversePage(leaf: leaf, key: ValueKey(number))
                  : BlocProvider(
                      create: (_) => VerseSelectionBloc(),
                      child: Original(leaf: leaf),
                    ),
            ),
            Row(
              children: [
                Text('$number', style: folio, textDirection: TextDirection.ltr),
                const SizedBox(width: R.l),
                Expanded(child: Divider(color: context.colors.outline)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.leaf, required this.style});
  final Leaf leaf;
  final TextStyle style;
  @override
  Widget build(BuildContext context) {
    final chapters = context.select((QuranReaderBloc b) => b.state.chapters);
    final last = leaf.words.last.ref;
    final name = chapters.isEmpty
        ? null
        : chapters[last.surah - 1].transliteration;
    final juz = leaf.juz.join('–');
    return Row(
      textDirection: TextDirection.ltr,
      children: [
        Expanded(
          child: Text(
            name == null
                ? ''
                : '${LocaleKeys.surahHeading.tr(context: context)} $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (juz.isNotEmpty)
          Text(
            '${LocaleKeys.juzHeading.tr(context: context)} $juz',
            style: style,
          ),
      ],
    );
  }
}

class Original extends StatelessWidget {
  const Original({super.key, required this.leaf});
  final Leaf leaf;
  @override
  Widget build(BuildContext context) {
    final chapters = context.select((QuranReaderBloc b) => b.state.chapters);
    final font = leaf.mushaf == Mushaf.kfgqpc
        ? ReaderAssets.hafs
        : ReaderAssets.font;
    final lines = <int, List<Word>>{};
    for (final w in leaf.words) {
      (lines[w.line] ??= []).add(w);
    }
    final titles = leaf.titles;
    final invocations = leaf.openings;
    // Keep the source order and omit only rows with no displayable content.
    final rows = {...lines.keys, ...titles.keys, ...invocations.keys}.toList()
      ..sort();
    final page = LayoutBuilder(
      builder: (c, bounds) {
        final height = math.min(
          bounds.maxHeight / rows.length,
          bounds.maxWidth * R.maxLineRatio,
        );
        // Use a full page as the reference even on the shorter opening spread.
        final inset = ((bounds.maxHeight - height * Mushaf.lines) / 2)
            .clamp(0.0, bounds.maxWidth * R.maxPageInset)
            .toDouble();
        final size = height / R.mushafLineHeight;
        return InteractiveViewer(
          minScale: 1,
          maxScale: R.zoom,
          panEnabled: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: inset),
                for (final i in rows)
                  SizedBox(
                    height: height,
                    width: bounds.maxWidth,
                    child: Center(
                      child: lines.containsKey(i)
                          ? ArabicLine(
                              words: lines[i]!,
                              centered: leaf.centeredLines.contains(i),
                              font: font,
                              size: size,
                              width: bounds.maxWidth,
                            )
                          : titles.containsKey(i)
                          ? SizedBox(
                              height: height * R.bannerHeight,
                              width: bounds.maxWidth,
                              child: SurahBanner(
                                number: titles[i]!,
                                name: chapters.isEmpty
                                    ? titles[i]!.toString()
                                    : chapters[titles[i]! - 1].name,
                                size: size,
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Transform.translate(
                                offset: Offset(0, -size * R.verseLift),
                                child: Text(
                                  invocations[i]!,
                                  textDirection: TextDirection.rtl,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontSize: size,
                                    fontFamily: font,
                                    fontWeight: FontWeight.normal,
                                    color: c.paper.ink,
                                    height: R.textHeight,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    // The bundled Mushaf fonts have only regular outlines. iOS Bold Text
    // otherwise synthesizes heavier strokes, including the vowel marks.
    if (Theme.of(context).platform != TargetPlatform.iOS) return page;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(boldText: false),
      child: page,
    );
  }
}

class ArabicLine extends StatelessWidget {
  const ArabicLine({
    super.key,
    required this.words,
    required this.centered,
    required this.font,
    required this.size,
    required this.width,
  });
  final List<Word> words;
  final bool centered;
  final String font;
  final double size, width;
  @override
  Widget build(BuildContext context) {
    final selected = context.watch<VerseSelectionBloc>().state;
    final active = context.select((QuranAudioBloc b) {
      final ref = b.state.active;
      return ref != null && words.any((w) => w.ref == ref)
          ? (ref: ref, word: b.state.word)
          : null;
    });
    final style = TextStyle(
      fontFamily: font,
      fontWeight: FontWeight.normal,
      fontSize: size,
      height: R.textHeight,
      color: context.paper.ink,
    );
    final short = centered || (words.length < 5 && words.last.end);
    return Semantics(
      label: words.map((w) => w.text).join(' '),
      customSemanticsActions: {
        for (final ref in words.map((w) => w.ref).toSet())
          CustomSemanticsAction(
            label: LocaleKeys.selectedVerse.tr(
              context: context,
              args: [ref.key],
            ),
          ): () =>
              VerseSelectionDialog.open(context, ref),
      },
      textDirection: TextDirection.rtl,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: short ? 0 : width),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            textDirection: TextDirection.rtl,
            children: [
              for (final word in words)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPressStart: (details) => VerseSelectionDialog.open(
                    context,
                    word.ref,
                    y: details.globalPosition.dy,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: size * R.lineGap / 2,
                    ),
                    child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : R.turn,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(R.s),
                        color:
                            (selected != null
                                ? word.ref == selected
                                : word.ref == active?.ref &&
                                      (active?.word == null ||
                                          !word.end &&
                                              word.position <= active!.word!))
                            ? context.paper.highlight
                            : context.paper.page.withAlpha(0),
                      ),
                      child: word.end
                          ? VerseMarker(text: word.text, size: size)
                          : Transform.translate(
                              offset: Offset(0, -size * R.verseLift),
                              child: Text(
                                word.text,
                                style: style,
                                textDirection: TextDirection.rtl,
                                textScaler: TextScaler.noScaling,
                                softWrap: false,
                              ),
                            ),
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

class VerseMarker extends StatelessWidget {
  const VerseMarker({super.key, required this.text, required this.size});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) {
    final ink = context.paper.ink;
    return SizedBox.square(
      dimension: size * R.markScale,
      child: CustomPaint(
        painter: _VerseFrame(ink),
        child: Align(
          alignment: const Alignment(0, .10),
          child: FractionallySizedBox(
            widthFactor: .59,
            heightFactor: .49,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                textDirection: TextDirection.rtl,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: size * R.markText,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerseFrame extends CustomPainter {
  const _VerseFrame(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    // Symmetric engraving in a 100 × 100 viewBox. Leave the paper visible.
    canvas.save();
    canvas.scale(size.width / 100);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.65
      ..color = ink;
    canvas.drawCircle(const Offset(50, 54), 34, pen);
    final side = Path()
      ..moveTo(50, 97)
      ..cubicTo(27, 97, 8, 79, 8, 55)
      ..quadraticBezierTo(5, 53, 1, 54)
      ..quadraticBezierTo(7, 43, 4, 32)
      ..quadraticBezierTo(14, 32, 20, 17)
      ..quadraticBezierTo(25, 27, 18, 42)
      ..quadraticBezierTo(13, 47, 8, 55)
      ..moveTo(21, 24)
      ..quadraticBezierTo(29, 15, 39, 13)
      ..cubicTo(34, 3, 48, 0, 50, 10)
      ..quadraticBezierTo(50, 14, 42, 20)
      ..moveTo(39, 13)
      ..lineTo(43, 19);
    canvas.drawPath(side, pen);
    canvas.translate(100, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(side, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VerseFrame oldDelegate) => oldDelegate.ink != ink;
}

class LoadStatus extends StatelessWidget {
  const LoadStatus({super.key, this.error, this.retry, this.loader});
  final Widget? loader;
  final Failure? error;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Center(
    child: error == null
        ? loader ?? const AlFrurqanLoader()
        : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error!.labelKey.tr(context: context),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed:
                      retry ??
                      () => context.read<QuranReaderBloc>().add(Retry()),
                  child: Text(LocaleKeys.retry.tr(context: context)),
                ),
              ],
            ),
          ),
  );
}

class ReversePage extends StatelessWidget {
  const ReversePage({super.key, required this.leaf});
  final Leaf leaf;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<QuranReaderBloc>().state;
    if (state.position.page != leaf.number) return const SizedBox.shrink();
    final edition = state.position.edition;
    final entries = state.entries;
    final type = edition?.tafsir == true ? Menu.tafsir : Menu.translation;
    final names = state.chapters.isEmpty
        ? ''
        : leaf.refs
              .map((v) => state.chapters[v.surah - 1].transliteration)
              .toSet()
              .join(' · ');
    final theme = Theme.of(context).textTheme;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            key: ValueKey(edition),
            slivers: [
              if (edition == null)
                SliverLayoutBuilder(
                  builder: (_, constraints) => SliverToBoxAdapter(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.viewportMainAxisExtent,
                      ),
                      child: EditionWelcome(names: names),
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(R.s),
                    child: Column(
                      children: [
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: R.s,
                          children: [
                            for (final menu in [Menu.translation, Menu.tafsir])
                              ChoiceChip(
                                label: Text(
                                  (menu == Menu.translation
                                          ? LocaleKeys.translationTab
                                          : LocaleKeys.tafsir)
                                      .tr(context: context),
                                ),
                                selected: type == menu,
                                showCheckmark: false,
                                selectedColor: context.colors.primary,
                                backgroundColor: context.colors.surface,
                                labelStyle: TextStyle(
                                  color: type == menu
                                      ? context.colors.onPrimary
                                      : context.colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                                shape: const StadiumBorder(),
                                side: BorderSide(
                                  color: type == menu
                                      ? context.colors.primary
                                      : context.colors.outline,
                                ),
                                onSelected: (_) => showChoices(context, menu),
                              ),
                          ],
                        ),
                        const SizedBox(height: R.m),
                        Material(
                          color: context.colors.primary.withValues(alpha: .07),
                          borderRadius: BorderRadius.circular(R.l),
                          child: ListTile(
                            leading: Icon(
                              type == Menu.translation
                                  ? Icons.translate
                                  : Icons.auto_stories_outlined,
                              color: context.colors.primary,
                            ),
                            title: Text(edition.name),
                            subtitle: Text(context.language(edition.language)),
                            trailing: const Icon(Icons.expand_more),
                            onTap: () => showChoices(context, type),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (entries == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadStatus(error: state.reverseError),
                  )
                else
                  SliverList.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, i) {
                      final item = entries[i];
                      final section =
                          i == 0 || entries[i - 1].ref.surah != item.ref.surah;
                      return Column(
                        children: [
                          if (section && state.chapters.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: R.l,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: context.colors.outline,
                                    ),
                                  ),
                                  Flexible(
                                    flex: 3,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: R.m,
                                      ),
                                      child: Text(
                                        state
                                            .chapters[item.ref.surah - 1]
                                            .transliteration,
                                        textAlign: TextAlign.center,
                                        style: theme.titleMedium?.copyWith(
                                          color: context.colors.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: context.colors.outline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          VerseNote(item: item),
                        ],
                      );
                    },
                  ),
              ],
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => context.read<QuranReaderBloc>().add(Flip()),
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(LocaleKeys.original.tr(context: context)),
        ),
      ],
    );
  }
}

class BookEmblem extends StatelessWidget {
  const BookEmblem({super.key});
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: R.emblem,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final angle in [0.0, math.pi / 4])
          Transform.rotate(
            angle: angle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.primary.withValues(alpha: .05),
                border: Border.all(
                  color: context.colors.primary.withValues(alpha: .28),
                ),
                borderRadius: BorderRadius.circular(R.l),
              ),
              child: const SizedBox.square(dimension: R.emblem - R.m),
            ),
          ),
        Icon(
          Icons.menu_book_outlined,
          size: R.xxl,
          color: context.colors.primary,
        ),
      ],
    ),
  );
}

class EditionChoice extends StatelessWidget {
  const EditionChoice({super.key, required this.menu});
  final Menu menu;
  @override
  Widget build(BuildContext context) {
    final translation = menu == Menu.translation;
    final colors = context.colors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.radius),
        side: BorderSide(color: colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: R.l,
          vertical: R.s,
        ),
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .09),
          child: Icon(
            translation ? Icons.translate : Icons.auto_stories_outlined,
            color: colors.primary,
          ),
        ),
        title: Text(
          (menu == Menu.translation
                  ? LocaleKeys.translation
                  : LocaleKeys.tafsir)
              .tr(context: context),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          (translation ? LocaleKeys.translationHint : LocaleKeys.tafsirHint).tr(
            context: context,
          ),
        ),
        trailing: Icon(Icons.chevron_right, color: colors.primary),
        onTap: () => showChoices(context, menu),
      ),
    );
  }
}

class VerseNote extends StatelessWidget {
  const VerseNote({super.key, required this.item});
  final Entry item;
  @override
  Widget build(BuildContext context) {
    final rtl = RegExp(r'^[^a-zA-Z\u0600-\u06ff]*[\u0600-\u06ff]')
        .hasMatch(item.text);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: R.s, vertical: R.m),
      child: Row(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: R.s,
              vertical: R.xs,
            ),
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(R.l),
            ),
            child: Text(
              item.ref.key,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: context.colors.primary),
            ),
          ),
          const SizedBox(width: R.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (item.continues)
                  Text(
                    LocaleKeys.more.tr(context: context),
                    style: TextStyle(color: context.colors.primary),
                  ),
                Text(
                  item.text,
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: R.body,
                    height: R.textHeight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class EditionWelcome extends StatelessWidget {
  const EditionWelcome({super.key, required this.names});
  final String names;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: R.canvas),
        child: Padding(
          padding: const EdgeInsets.all(R.m),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BookEmblem(),
              const SizedBox(height: R.xl),
              if (names.isNotEmpty)
                Text(
                  names,
                  textAlign: TextAlign.center,
                  style: theme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(height: R.s),
              Text(
                LocaleKeys.chooseEdition.tr(context: context),
                textAlign: TextAlign.center,
                style: theme.bodyLarge?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: R.xl),
              const EditionChoice(menu: Menu.translation),
              const SizedBox(height: R.m),
              const EditionChoice(menu: Menu.tafsir),
            ],
          ),
        ),
      ),
    );
  }
}

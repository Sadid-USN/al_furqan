import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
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
import 'wood_surface.dart';

class ReaderPaper extends StatelessWidget {
  const ReaderPaper({
    super.key,
    this.zoom,
    required this.number,
    required this.back,
  });
  final TransformationController? zoom;
  final int number;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final leaf = context.select((QuranReaderBloc b) => b.state.pages[number]);
    final error = context.select((QuranReaderBloc b) => b.state.errors[number]);
    final parallel = context.select((QuranReaderBloc b) => b.state.parallel);
    final paper = context.paper;
    final original = !back && !parallel;
    final whitePage = original && context.colors.brightness == Brightness.light;
    final folio = TextStyle(
      fontSize: R.folio,
      fontWeight: FontWeight.w600,
      color: paper.label,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: whitePage ? context.mushafBackground : null,
        gradient: whitePage
            ? null
            : LinearGradient(colors: [paper.edge, paper.page, paper.edge]),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: original ? R.s : R.m,
          vertical: R.s,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leaf != null && !back) PageHeading(leaf: leaf),
            Expanded(
              child: leaf == null
                  ? LoadStatus(error: error, loader: const ReaderLoader())
                  : back
                  ? ReversePage(leaf: leaf, key: ValueKey(number))
                  : BlocProvider(
                      create: (_) => VerseSelectionBloc(),
                      child: parallel
                          ? ReversePage(
                              leaf: leaf,
                              parallel: true,
                              key: ValueKey(number),
                            )
                          : Original(leaf: leaf, zoom: zoom),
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
  const PageHeading({super.key, required this.leaf});
  final Leaf leaf;

  @override
  Widget build(BuildContext context) {
    final chapters = context.select((QuranReaderBloc b) => b.state.chapters);
    final name = chapters.isEmpty
        ? ''
        : chapters[leaf.words.first.ref.surah - 1].english;
    final ink = context.paper.ink;
    final diameter = MediaQuery.textScalerOf(context).scale(R.heading);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: R.xs),
      child: DefaultTextStyle(
        style: TextStyle(
          fontSize: R.heading,
          fontWeight: FontWeight.w400,
          height: R.textHeight,
          letterSpacing: 0,
          color: ink,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (context.select(
                  (QuranReaderBloc b) => b.state.position.tajweed,
                ) &&
                leaf.tajweed.isEmpty)
              Tooltip(
                message: LocaleKeys.tajweedUnavailable.tr(context: context),
                child: Icon(Icons.info_outline, size: diameter, color: ink),
              ),
            Expanded(
              child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leaf.juz.isNotEmpty)
                      Text(
                        '${LocaleKeys.juz.tr(context: context)} ${leaf.juz.first}',
                      ),
                    if (leaf.hizb.isNotEmpty) ...[
                      const SizedBox(width: R.xl),
                      if (leaf.quarter case final quarter?) ...[
                        Semantics(
                          label: LocaleKeys.hizbQuarter.tr(
                            context: context,
                            args: ['$quarter'],
                          ),
                          child: CustomPaint(
                            size: Size.square(diameter),
                            painter: _Quarter(quarter, ink),
                          ),
                        ),
                        const SizedBox(width: R.xs),
                      ],
                      Text(
                        '${LocaleKeys.hizb.tr(context: context)} ${leaf.hizb.first}',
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

class _Quarter extends CustomPainter {
  const _Quarter(this.quarter, this.ink);
  final int quarter;
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = R.quarterStroke;
    canvas.drawOval(bounds.deflate(R.quarterStroke / 2), pen);
    canvas.drawArc(
      bounds.deflate(R.quarterInset),
      -math.pi / 2,
      2 * math.pi * quarter / Mushaf.quartersPerHizb,
      true,
      pen..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_Quarter old) => quarter != old.quarter || ink != old.ink;
}

Map<Word, TextSpan> _tajweedSpans(
  BuildContext context,
  Leaf leaf,
  bool enabled,
) => <Word, TextSpan>{
  if (enabled)
    for (final entry in leaf.tajweed.entries)
      entry.key: TextSpan(
        children: [
          for (final run in entry.value)
            TextSpan(
              text: run.text,
              style: run.rule == null
                  ? null
                  : TextStyle(color: context.tajweedInk(run.rule!)),
            ),
        ],
      ),
};

class Original extends StatelessWidget {
  const Original({super.key, required this.leaf, required this.zoom});
  final TransformationController? zoom;
  final Leaf leaf;
  @override
  Widget build(BuildContext context) {
    final chapters = context.select((QuranReaderBloc b) => b.state.chapters);
    final enabled = context.select(
      (QuranReaderBloc b) => b.state.position.tajweed,
    );
    final spans = _tajweedSpans(context, leaf, enabled);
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
        // Match the width to a full Mushaf page, even on short opening
        // pages. Otherwise RTL justification spreads words across the screen.
        final width = MediaQuery.orientationOf(c) == Orientation.landscape
            ? math.min(
                bounds.maxWidth,
                bounds.maxHeight / (Mushaf.lines * R.maxLineRatio),
              )
            : bounds.maxWidth;
        final height = math.min(
          bounds.maxHeight / rows.length,
          width * R.maxLineRatio,
        );
        // Use a full page as the reference even on the shorter opening spread.
        final inset = ((bounds.maxHeight - height * Mushaf.lines) / 2)
            .clamp(
              0.0,
              rows.length < Mushaf.lines
                  ? height * R.bannerHeight / 2
                  : width * R.maxPageInset,
            )
            .toDouble();
        final preferred = height / R.mushafLineHeight;
        final diameter = height * R.markDiameter;
        final style = _pageStyle(
          lines.values,
          spans,
          width,
          diameter,
          TextStyle(
            inherit: false,
            fontFamily: font,
            fontWeight: FontWeight.normal,
            fontSize: preferred,
            height: R.textHeight,
            color: c.mushafInk,
            locale: Localizations.localeOf(c),
          ),
        );
        return InteractiveViewer(
          key: ValueKey(bounds.biggest),
          minScale: 1,
          maxScale: R.zoom,
          transformationController: zoom,
          child: Align(
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: inset),
                for (final i in rows)
                  SizedBox(
                    height: height,
                    width: width,
                    child: Center(
                      child: lines.containsKey(i)
                          ? ArabicLine(
                              words: lines[i]!,
                              spans: spans,
                              lineHeight: height,
                              pageWords: leaf.words,
                              centered: leaf.centeredLines.contains(i),
                              style: style,
                              diameter: diameter,
                            )
                          : titles.containsKey(i)
                          ? SizedBox(
                              height: height * R.bannerHeight,
                              width: width,
                              child: SurahBanner(
                                number: titles[i]!,
                                name: chapters.isEmpty
                                    ? titles[i]!.toString()
                                    : chapters[titles[i]! - 1].name,
                                size: preferred,
                              ),
                            )
                          : Basmala(
                              source: invocations[i]!,
                              width: width,
                              height: height,
                            ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    return _RegularArabic(child: page);
  }
}

/// Both Mushaf fonts have regular outlines only. Synthetic bold also
/// thickens vowel marks. Preserve the user's text scaling and translation style.
class _RegularArabic extends StatelessWidget {
  const _RegularArabic({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!MediaQuery.boldTextOf(context)) return child;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(boldText: false),
      child: child,
    );
  }
}

// Measure the shaped words once per page layout. Reserve fixed space for
// verse frames before fitting the same type size to every line.
TextStyle _pageStyle(
  Iterable<List<Word>> lines,
  Map<Word, TextSpan> spans,
  double width,
  double diameter,
  TextStyle preferred,
) {
  final painter = TextPainter(
    textDirection: TextDirection.rtl,
    maxLines: 1,
    locale: preferred.locale,
  );
  final size = preferred.fontSize!;
  var scale = 1.0;
  try {
    for (final line in lines) {
      var available = width - R.rule;
      var needed = line.length * size * R.lineGap;
      for (final word in line) {
        if (word.end) {
          available -= diameter * R.markAspect;
        } else {
          painter.text = TextSpan(
            text: spans.containsKey(word) ? null : word.text,
            children: spans[word]?.children,
            style: preferred,
          );
          painter.layout();
          needed += painter.width;
        }
      }
      if (needed > available && needed > 0) {
        scale = math.min(scale, available / needed);
      }
    }
    return preferred.copyWith(fontSize: size * scale.clamp(0.0, 1.0));
  } finally {
    painter.dispose();
  }
}

class ArabicLine extends StatelessWidget {
  const ArabicLine({
    super.key,
    required this.words,
    required this.spans,
    required this.lineHeight,
    required this.pageWords,
    required this.centered,
    required this.style,
    required this.diameter,
  });
  final Map<Word, TextSpan> spans;
  final List<Word> words;
  final double lineHeight;
  final List<Word> pageWords;

  void _select(BuildContext context, Verse ref) {
    final box = context.findRenderObject()! as RenderBox;
    final line = words.first.line;
    final first = pageWords.firstWhere((w) => w.ref == ref).line;
    final last = pageWords.lastWhere((w) => w.ref == ref).line;
    final center = box.size.height / 2;
    final top = box.localToGlobal(
      Offset(0, center + (first - line - .5) * lineHeight),
    );
    final bottom = box.localToGlobal(
      Offset(box.size.width, center + (last - line + .5) * lineHeight),
    );
    VerseSelectionDialog.open(context, ref, Rect.fromPoints(top, bottom));
  }

  final bool centered;
  final TextStyle style;
  final double diameter;
  @override
  Widget build(BuildContext context) {
    final focus = context.select((QuranReaderBloc b) => b.state.focus);
    final selected = context.watch<VerseSelectionBloc>().state ?? focus?.ref;
    final active = context.select((QuranAudioBloc b) {
      final ref = b.state.active;
      return ref != null && words.any((w) => w.ref == ref)
          ? (ref: ref, word: b.state.word)
          : null;
    });
    final size = style.fontSize!;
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
              _select(context, ref),
      },
      textDirection: TextDirection.rtl,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: short ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        textDirection: TextDirection.rtl,
        children: [
          for (final word in words)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: () => _select(context, word.ref),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: size * R.lineGap / 2),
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
                  child: Transform.translate(
                    offset: Offset(0, -size * R.verseLift),
                    child: word.end
                        ? VerseMarker(text: word.text, size: diameter)
                        : spans[word] != null
                        ? Text.rich(
                            spans[word]!,
                            style: style,
                            textDirection: TextDirection.rtl,
                            textScaler: TextScaler.noScaling,
                            softWrap: false,
                          )
                        : Text(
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
    );
  }
}

class VerseMarker extends StatelessWidget {
  const VerseMarker({super.key, required this.text, required this.size});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) {
    final ink = context.mushafInk;
    return SizedBox(
      width: size * R.markAspect,
      height: size,
      child: CustomPaint(
        painter: _VerseFrame(ink, context.mushafBackground),
        child: Align(
          alignment: const Alignment(0, .04),
          child: Text(
            text,
            textDirection: TextDirection.rtl,
            textScaler: TextScaler.noScaling,
            softWrap: false,
            style: TextStyle(
              inherit: false,
              // Hafs shapes digits into its own frame. Amiri keeps them plain.
              fontFamily: ReaderAssets.font,
              fontSize: size * R.markText,
              fontWeight: FontWeight.normal,
              height: 1,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _VerseFrame extends CustomPainter {
  const _VerseFrame(this.ink, this.background);
  final Color background;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    // One engraved cap, reflected around the digit baseline.
    canvas.save();
    canvas.scale(size.height / 100);
    canvas.translate(39, 50);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..color = ink;
    canvas.drawCircle(Offset.zero, 37, pen);
    final cap = Path()
      ..moveTo(-36, -8)
      ..quadraticBezierTo(-32, -28, -17, -34)
      ..cubicTo(-15, -42, -6, -42, 0, -50)
      ..cubicTo(6, -42, 15, -42, 17, -34)
      ..quadraticBezierTo(32, -28, 36, -8)
      ..cubicTo(27, -27, -27, -27, -36, -8)
      ..close();
    final scroll = Path()
      ..moveTo(0, -22)
      ..cubicTo(2, -36, 19, -35, 15, -27)
      ..cubicTo(13, -23, 7, -26, 10, -29)
      ..moveTo(16, -23)
      ..cubicTo(22, -29, 30, -17, 23, -20)
      ..moveTo(0, -34)
      ..quadraticBezierTo(6, -38, 0, -43);
    // Trace the scrolls in the paper colour.
    final engraving = Paint()..color = ink;
    final cut = Paint()
      ..color = background
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var n = 0; n < 2; n++) {
      canvas.drawPath(cap, engraving);
      canvas.save();
      canvas.clipPath(cap);
      for (var side = 0; side < 2; side++) {
        canvas.drawPath(scroll, cut);
        canvas.scale(-1, 1);
      }
      canvas.restore();
      canvas.scale(1, -1);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VerseFrame oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.background != background;
}

class LoadStatus extends StatelessWidget {
  const LoadStatus({super.key, this.error, this.retry, this.loader});
  final Widget? loader;
  final Failure? error;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Center(
    child: error == null
        ? loader ?? const WoodLoader()
        : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error!.labelKey.tr(context: context),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: hapticTap(
                    retry ?? () => context.read<QuranReaderBloc>().add(Retry()),
                  ),
                  child: Text(LocaleKeys.retry.tr(context: context)),
                ),
              ],
            ),
          ),
  );
}

class ReversePage extends StatelessWidget {
  const ReversePage({super.key, required this.leaf, this.parallel = false});
  final bool parallel;
  final Leaf leaf;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<QuranReaderBloc>().state;
    if (state.position.page != leaf.number) return const SizedBox.shrink();
    final edition = state.position.edition;
    final entries = state.entries;
    final spans = _tajweedSpans(
      context,
      leaf,
      parallel && state.position.tajweed,
    );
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
            key: parallel ? PageStorageKey(edition) : ValueKey(edition),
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
                        if (!parallel)
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: R.s,
                            children: [
                              for (final menu in [
                                Menu.translation,
                                Menu.tafsir,
                              ])
                                WoodChoice(
                                  label:
                                      (menu == Menu.translation
                                              ? LocaleKeys.translationTab
                                              : LocaleKeys.tafsir)
                                          .tr(context: context),
                                  selected: type == menu,
                                  onTap: () => showChoices(context, menu),
                                ),
                            ],
                          ),
                        if (!parallel) const SizedBox(height: R.m),
                        WoodControl(
                          card: true,
                          child: ListTile(
                            iconColor: context.colors.woodInk,
                            textColor: context.colors.woodInk,
                            leading: Icon(
                              type == Menu.translation
                                  ? Icons.translate
                                  : Icons.auto_stories_outlined,
                            ),
                            title: Text(
                              edition.name,
                              style: theme.titleMedium?.copyWith(
                                color: context.colors.woodInk,
                                fontFamily: R.librarySerif,
                                fontFamilyFallback: R.libraryFallback,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              context.language(edition.language),
                              style: theme.bodyMedium?.copyWith(
                                color: context.colors.woodInk,
                              ),
                            ),
                            trailing: const Icon(Icons.expand_more),
                            onTap: hapticTap(() => showChoices(context, type)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (entries == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadStatus(
                      error: state.reverseError,
                      loader: const WoodLoader(),
                    ),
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
                          if (parallel) ...[
                            if (!section)
                              Divider(color: context.colors.outline),
                            if (item.ref.ayah == 1)
                              for (final title in leaf.titles.entries)
                                if (title.value == item.ref.surah)
                                  if (leaf.openings[title.key + 1]
                                      case final opening?)
                                    LayoutBuilder(
                                      builder: (_, box) => Center(
                                        child: _RegularArabic(
                                          child: Basmala(
                                            source: opening,
                                            width: box.maxWidth,
                                            height: R.playSize,
                                          ),
                                        ),
                                      ),
                                    ),
                            _ParallelArabic(
                              words: state.arabic[item.ref]!,
                              mushaf: leaf.mushaf,
                              spans: spans,
                            ),
                          ],
                          VerseNote(item: item),
                        ],
                      );
                    },
                  ),
              ],
            ],
          ),
        ),
        if (!parallel)
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: R.xs,
              horizontal: R.s,
            ),
            child: WoodControl(
              accent: true,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: context.colors.woodOnKey,
                  padding: const EdgeInsets.symmetric(horizontal: R.xl),
                  textStyle: theme.labelLarge?.copyWith(
                    fontFamily: R.librarySerif,
                    fontFamilyFallback: R.libraryFallback,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: hapticTap(
                  () => context.read<QuranReaderBloc>().add(Flip()),
                ),
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(
                  LocaleKeys.returnToMushaf.tr(context: context),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ParallelArabic extends StatelessWidget {
  const _ParallelArabic({
    required this.words,
    required this.mushaf,
    required this.spans,
  });
  final List<Word> words;
  final int mushaf;
  final Map<Word, TextSpan> spans;

  @override
  Widget build(BuildContext context) {
    final ref = words.first.ref;
    final selected = context.watch<VerseSelectionBloc>().state;
    final active = context.select((QuranAudioBloc b) => b.state.active == ref);
    return GestureDetector(
      onLongPress: () {
        final box = context.findRenderObject()! as RenderBox;
        VerseSelectionDialog.open(
          context,
          ref,
          box.localToGlobal(Offset.zero) & box.size,
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(R.s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(R.m),
          color: (selected == null ? active : selected == ref)
              ? context.paper.highlight
              : null,
        ),
        child: _RegularArabic(
          child: Text.rich(
            TextSpan(
              children: [
                for (final (i, word) in words.indexed) ...[
                  if (i > 0) const TextSpan(text: ' '),
                  spans[word] ?? TextSpan(text: word.text),
                ],
              ],
            ),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              inherit: false,
              fontFamily: mushaf == Mushaf.kfgqpc
                  ? ReaderAssets.hafs
                  : ReaderAssets.font,
              fontSize: R.parallelArabic,
              fontWeight: FontWeight.normal,
              height: R.lineHeight,
              color: context.paper.ink,
            ),
          ),
        ),
      ),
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
    return WoodCard(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: R.l,
          vertical: R.s,
        ),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(R.m),
          child: WoodSurface(
            radius: R.m,
            child: SizedBox.square(
              dimension: R.handle,
              child: Icon(
                translation ? Icons.translate : Icons.auto_stories_outlined,
                color: colors.woodInk,
              ),
            ),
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
        onTap: hapticTap(() => showChoices(context, menu)),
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

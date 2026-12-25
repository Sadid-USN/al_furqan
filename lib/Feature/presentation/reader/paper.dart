import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/assets.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'reader_bloc.dart';
import 'audio_bloc.dart';
import 'controls.dart';
import 'ornament.dart';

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
                  ? LoadStatus(error: error)
                  : back
                  ? ReversePage(leaf: leaf, key: ValueKey(number))
                  : Original(leaf: leaf),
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
            name == null ? '' : '${context.t('surahHeading')} $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (juz.isNotEmpty)
          Text('${context.t('juzHeading')} $juz', style: style),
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
    final lines = <int, List<Word>>{};
    for (final w in leaf.words) {
      (lines[w.line] ??= []).add(w);
    }
    final titles = {
      if (chapters.isNotEmpty)
        for (final e in leaf.titles.entries) e.key: chapters[e.value - 1].name,
    };
    final invocations = leaf.openings;
    return LayoutBuilder(
      builder: (c, bounds) {
        final rows = lines.keys.last;
        final height = math.min(
          bounds.maxHeight / rows,
          bounds.maxWidth * R.maxLineRatio,
        );
        final size = math.min(
          bounds.maxWidth * R.arabic / R.canvas,
          height / R.lineHeight,
        );
        return InteractiveViewer(
          minScale: 1,
          maxScale: R.zoom,
          panEnabled: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 1; i <= rows; i++)
                  SizedBox(
                    height: height,
                    width: bounds.maxWidth,
                    child: Center(
                      child: lines.containsKey(i)
                          ? ArabicLine(
                              words: lines[i]!,
                              size: size,
                              width: bounds.maxWidth,
                            )
                          : titles.containsKey(i)
                          ? SizedBox(
                              height: height * R.bannerHeight,
                              width: bounds.maxWidth,
                              child: SurahBanner(name: titles[i]!, size: size),
                            )
                          : invocations.containsKey(i)
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Transform.translate(
                                offset: Offset(0, -size * R.verseLift),
                                child: Text(
                                  invocations[i]!,
                                  textDirection: TextDirection.rtl,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontSize: size,
                                    fontFamily: ReaderAssets.font,
                                    color: c.paper.ink,
                                    height: R.textHeight,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ArabicLine extends StatelessWidget {
  const ArabicLine({
    super.key,
    required this.words,
    required this.size,
    required this.width,
  });
  final List<Word> words;
  final double size, width;
  @override
  Widget build(BuildContext context) {
    final active = context.select((QuranAudioBloc b) {
      final ref = b.state.active;
      return ref != null && words.any((w) => w.ref == ref)
          ? (ref: ref, word: b.state.word)
          : null;
    });
    final style = TextStyle(
      fontFamily: ReaderAssets.font,
      fontSize: size,
      height: R.textHeight,
      color: context.paper.ink,
    );
    final short = words.length < 5 && words.last.end;
    return Semantics(
      label: words.map((w) => w.text).join(' '),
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
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: size * R.lineGap / 2,
                  ),
                  child: AnimatedContainer(
                    duration: R.turn,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(R.s),
                      color:
                          word.ref == active?.ref &&
                              (active?.word == null ||
                                  !word.end && word.position <= active!.word!)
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
    final accent = context.paper.gold;
    return Container(
      width: size * R.markScale,
      height: size * R.markScale,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(accent.withAlpha(14), context.paper.page),
        border: Border.all(color: accent, width: R.rule),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          textDirection: TextDirection.rtl,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: size * R.markText,
            height: 1,
            color: accent,
          ),
        ),
      ),
    );
  }
}

class LoadStatus extends StatelessWidget {
  const LoadStatus({super.key, this.error, this.retry});
  final Failure? error;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Center(
    child: error == null
        ? CircularProgressIndicator(semanticsLabel: context.t('loading'))
        : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.t(error!.name), textAlign: TextAlign.center),
                TextButton(
                  onPressed:
                      retry ??
                      () => context.read<QuranReaderBloc>().add(Retry()),
                  child: Text(context.t('retry')),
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
    final edition = state.position.edition;
    final entries = state.entries;
    if (state.position.page != leaf.number) return const SizedBox.shrink();
    final type = edition?.tafsir == true ? Menu.tafsir : Menu.translation;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(R.s),
            children: [
              Text(
                '${context.t(edition == null ? 'flip' : type.name)} · ${leaf.number}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: R.l),
              if (edition == null)
                Text(context.t('notice'))
              else
                Text(
                  [
                    edition.name,
                    edition.language,
                  ].where((s) => s.isNotEmpty).join(' · '),
                ),
              const SizedBox(height: R.s),
              Wrap(
                spacing: R.s,
                children: [
                  for (final menu in [Menu.translation, Menu.tafsir])
                    OutlinedButton(
                      onPressed: () => showChoices(context, menu),
                      child: Text(context.t(menu.name)),
                    ),
                ],
              ),
              const SizedBox(height: R.l),
              if (state.chapters.isNotEmpty)
                Card.outlined(
                  child: Padding(
                    padding: const EdgeInsets.all(R.m),
                    child: Text(
                      leaf.refs
                          .map(
                            (v) => state.chapters[v.surah - 1].transliteration,
                          )
                          .toSet()
                          .join(' · '),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              if (edition != null && entries == null)
                LoadStatus(error: state.reverseError),
              if (entries != null)
                for (final item in entries) ...[
                  Text(
                    [
                      item.ref.key,
                      if (item.continues) context.t('more'),
                    ].join(' · '),
                    style: TextStyle(color: context.paper.gold),
                  ),
                  const SizedBox(height: R.s),
                  Text(
                    item.text,
                    textDirection:
                        RegExp(r'^[^a-zA-Z\u0600-\u06ff]*[\u0600-\u06ff]')
                            .hasMatch(item.text)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    style: const TextStyle(fontSize: R.body, height: 1.6),
                  ),
                  const Divider(height: R.xxl),
                ],
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => context.read<QuranReaderBloc>().add(Flip()),
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(context.t('original')),
        ),
      ],
    );
  }
}

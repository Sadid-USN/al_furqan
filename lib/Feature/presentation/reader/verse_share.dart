import 'dart:typed_data';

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
import 'wood_surface.dart';

sealed class _Event {}

final class _Preview extends _Event {
  _Preview(this.dark);
  final bool dark;
}

final class _Share extends _Event {
  _Share(this.origin);
  final Rect origin;
}

class _CardState {
  const _CardState(
    this.dark, {
    this.png,
    this.busy = false,
    this.failure,
    this.failed = false,
  });
  final bool dark, busy, failed;
  final Uint8List? png;
  final Failure? failure;
}

class _CardBloc extends Bloc<_Event, _CardState> {
  _CardBloc(
    QuranReaderBloc reader,
    Leaf page,
    Verse ref,
    String credit,
    bool dark,
  ) : super(_CardState(dark)) {
    on<_Preview>((event, emit) async {
      emit(_CardState(event.dark, busy: true));
      try {
        final chapter = reader.state.chapters
            .where((c) => c.number == ref.surah)
            .firstOrNull;
        final text = await ReadPage(reader.repo).completeVerse(page, ref);
        if (emit.isDone) return;
        final bytes = await VerseCard(
          text: text,
          caption: [
            if (chapter != null) chapter.transliteration,
            ref.key,
          ].join('  ·  '),
          credit: credit,
          mushaf: page.mushaf,
          dark: event.dark,
        ).png();
        if (!emit.isDone) emit(_CardState(event.dark, png: bytes));
      } on Failure catch (failure) {
        if (!emit.isDone) emit(_CardState(event.dark, failure: failure));
      } on Exception {
        if (!emit.isDone) emit(_CardState(event.dark, failed: true));
      }
    });
    on<_Share>((event, emit) async {
      final png = state.png;
      if (png == null || state.busy) return;
      emit(_CardState(state.dark, png: png, busy: true));
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(png, mimeType: 'image/png')],
            fileNameOverrides: ['Al-Furqan-${ref.surah}-${ref.ayah}.png'],
            sharePositionOrigin: event.origin,
          ),
        );
        if (!emit.isDone) emit(_CardState(state.dark, png: png));
      } on Exception {
        if (!emit.isDone) emit(_CardState(state.dark, png: png, failed: true));
      }
    });
    add(_Preview(dark));
  }
}

class VerseShareDialog extends StatelessWidget {
  const VerseShareDialog._(this.ref);
  final Verse ref;

  static Future<void> open(BuildContext context, Verse ref) async {
    final reader = context.read<QuranReaderBloc>();
    final page = reader.state.current;
    if (page == null || !page.refs.contains(ref)) return;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final credit = LocaleKeys.title.tr(context: context);
    await showDialog<void>(
      context: context,
      builder: (_) => BlocProvider(
        create: (_) => _CardBloc(reader, page, ref, credit, dark),
        child: WoodTheme(child: VerseShareDialog._(ref)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<_CardBloc>();
    final state = bloc.state;
    final colors = context.colors;
    final bytes = state.png;
    return Dialog(
      backgroundColor: context.paper.page,
      insetPadding: const EdgeInsets.all(R.l),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.corner),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: R.dialogWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(R.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      LocaleKeys.shareVerse.tr(context: context),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: LocaleKeys.close.tr(context: context),
                    onPressed: hapticTap(() => Navigator.pop(context)),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: R.s),
              if (bytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(R.m),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.fitWidth,
                    semanticLabel: LocaleKeys.selectedVerse.tr(
                      context: context,
                      args: [ref.key],
                    ),
                  ),
                )
              else if (state.busy)
                const AspectRatio(
                  aspectRatio: .8,
                  child: Center(
                    child: WoodLoader(icon: Icons.ios_share_rounded),
                  ),
                ),
              if (state.failed || state.failure != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: R.m),
                  child: Text(
                    (state.failure?.labelKey ?? LocaleKeys.shareError).tr(
                      context: context,
                    ),
                    style: TextStyle(color: colors.error),
                  ),
                ),
              const SizedBox(height: R.l),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  for (final dark in [false, true])
                    ButtonSegment(
                      value: dark,
                      icon: Icon(
                        dark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                      ),
                      label: Text(
                        (dark ? LocaleKeys.cardDark : LocaleKeys.cardLight).tr(
                          context: context,
                        ),
                      ),
                    ),
                ],
                selected: {state.dark},
                onSelectionChanged: hapticChoice<Set<bool>>(
                  state.busy
                      ? null
                      : (value) => bloc.add(_Preview(value.single)),
                ),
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
                            if (bytes == null) {
                              bloc.add(_Preview(state.dark));
                              return;
                            }
                            final box = button.findRenderObject()! as RenderBox;
                            bloc.add(
                              _Share(box.localToGlobal(Offset.zero) & box.size),
                            );
                          },
                  ),
                  icon: Icon(
                    bytes == null
                        ? Icons.refresh_rounded
                        : Icons.ios_share_rounded,
                  ),
                  label: Text(
                    (bytes == null ? LocaleKeys.retry : LocaleKeys.shareImage)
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

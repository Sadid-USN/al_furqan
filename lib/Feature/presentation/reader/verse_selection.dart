import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'controls.dart';
import 'reader_bloc.dart';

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
    required this.above,
  });
  final Verse ref;
  final bool above;

  static Future<void> open(BuildContext context, Verse ref, {double? y}) async {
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
    final above = y != null && y > MediaQuery.sizeOf(context).height / 2;
    selection.add(SelectVerse(ref));
    reader.add(const Pin(true));
    try {
      final action = await showDialog<VerseAction>(
        context: context,
        barrierColor: context.colors.shadow.withAlpha(32),
        builder: (_) => VerseSelectionDialog(ref: ref, above: above),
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final voice = context.select((QuranReaderBloc b) => b.state.position.voice);
    return Dialog(
      alignment: above ? Alignment.topCenter : Alignment.bottomCenter,
      insetPadding: const EdgeInsets.all(R.l),
      backgroundColor: context.paper.page,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.corner),
        side: BorderSide(color: colors.outline),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(R.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: R.radius,
                  backgroundColor: colors.primary.withAlpha(22),
                  child: Icon(Icons.graphic_eq_rounded, color: colors.primary),
                ),
                const SizedBox(width: R.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleKeys.selectedVerse.tr(
                          context: context,
                          args: [ref.key],
                        ),
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        voice?.name ??
                            LocaleKeys.chooseVoice.tr(context: context),
                        style: text.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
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
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(R.touch),
              ),
              onPressed: () => Navigator.pop(context, VerseAction.fromHere),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                LocaleKeys.playFromVerse.tr(context: context),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: R.xs),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(R.touch),
              ),
              onPressed: () => Navigator.pop(context, VerseAction.only),
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: Text(
                LocaleKeys.playOnlyVerse.tr(context: context),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

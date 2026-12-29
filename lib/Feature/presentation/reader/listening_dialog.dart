import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../common/assets.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'failure_label.dart';
import 'listening_guard.dart';
import 'wood_surface.dart';

final class _LoadVerse {}

typedef _Quote = ({ListeningVerse? verse, Failure? error});

class _QuoteBloc extends Bloc<_LoadVerse, _Quote> {
  _QuoteBloc(ReaderRepository repo, String locale)
    : super((verse: null, error: null)) {
    on<_LoadVerse>((event, emit) async {
      emit((verse: null, error: null));
      try {
        final verse = await repo.listeningVerse(locale);
        if (!emit.isDone) emit((verse: verse, error: null));
      } on Failure catch (e) {
        if (!emit.isDone) emit((verse: null, error: e));
      }
    });
  }
}

class ListeningDialog extends StatelessWidget {
  const ListeningDialog({super.key, required this.locked});
  final bool locked;
  static Future<void> open(BuildContext context) {
    final guard = context.read<ListeningGuard>();
    final locked = guard.locked;
    return showDialog<void>(
      context: context,
      builder: (c) => BlocListener<ListeningGuard, int>(
        bloc: guard,
        listenWhen: (_, count) => locked && count == 0,
        listener: (c, _) {
          if (ModalRoute.of(c)?.isCurrent == true) Navigator.pop(c);
        },
        child: WoodTheme(child: ListeningDialog(locked: locked)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale == AppLocales.russian ? 'ru' : 'en';
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: context.paper.page,
      insetPadding: const EdgeInsets.all(R.l),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.corner),
        side: BorderSide(color: colors.outline),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(R.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: R.corner,
              backgroundColor: colors.primary.withAlpha(22),
              child: Icon(
                locked ? Icons.lock_clock_outlined : Icons.headphones_rounded,
                color: colors.primary,
                size: R.xxl,
              ),
            ),
            const SizedBox(height: R.l),
            Text(
              (locked ? LocaleKeys.listenLock : LocaleKeys.listenTitle).tr(
                context: context,
              ),
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: R.s),
            Text(
              (locked ? LocaleKeys.listenWait : LocaleKeys.listenGently).tr(
                context: context,
              ),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (!locked) ...[
              const SizedBox(height: R.l),
              BlocProvider(
                create: (c) =>
                    _QuoteBloc(c.read<ReaderRepository>(), locale)
                      ..add(_LoadVerse()),
                child: const _VerseCard(),
              ),
            ],
            const SizedBox(height: R.xl),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(R.touch),
              ),
              onPressed: hapticTap(() => Navigator.pop(context)),
              child: Text(LocaleKeys.understood.tr(context: context)),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseCard extends StatelessWidget {
  const _VerseCard();
  @override
  Widget build(BuildContext context) {
    final state = context.watch<_QuoteBloc>().state;
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary.withAlpha(14),
        borderRadius: BorderRadius.circular(R.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(R.l),
        child: Column(
          children: [
            Text(
              LocaleKeys.listenReference.tr(context: context),
              style: text.labelLarge?.copyWith(color: colors.primary),
            ),
            const SizedBox(height: R.s),
            if (state.verse case final verse?) ...[
              Text(
                verse.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: ReaderAssets.font,
                  fontSize: R.xl,
                  height: R.lineHeight,
                  color: context.paper.ink,
                ),
              ),
              const SizedBox(height: R.m),
              Text(
                verse.translation,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: R.m),
              Text(
                verse.edition,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ] else if (state.error case final error?) ...[
              Text(
                error.labelKey.tr(context: context),
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: hapticTap(
                  () => context.read<_QuoteBloc>().add(_LoadVerse()),
                ),
                child: Text(LocaleKeys.retry.tr(context: context)),
              ),
            ] else
              const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

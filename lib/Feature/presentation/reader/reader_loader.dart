import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/al_frurqan_loader.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'reader_bloc.dart';
import 'wood_surface.dart';

class ReaderLoader extends StatelessWidget {
  const ReaderLoader({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.select((QuranReaderBloc b) => b.state.preparation);
    final step = progress?.step;
    final title = switch (step) {
      PreparationStep.downloadText => LocaleKeys.downloadText,
      PreparationStep.checkText => LocaleKeys.checkText,
      PreparationStep.saveText => LocaleKeys.saveText,
      PreparationStep.downloadLayout => LocaleKeys.downloadLayout,
      PreparationStep.checkLayout => LocaleKeys.checkLayout,
      PreparationStep.saveLayout => LocaleKeys.saveLayout,
      null => LocaleKeys.loading,
    }.tr(context: context);
    final stage = step == null
        ? null
        : LocaleKeys.loadingStep.tr(
            context: context,
            args: ['${step.index + 1}', '${PreparationStep.values.length}'],
          );
    final bytes = progress?.bytes ?? 0;
    final fraction = progress?.fraction;
    final amount = bytes / 1000000;
    final detail = [
      ?stage,
      if (bytes > 0)
        LocaleKeys.receivedMb.tr(
          context: context,
          args: [
            amount
                .toStringAsFixed(1)
                .replaceAll(
                  '.',
                  context.locale.languageCode == 'ru' ? ',' : '.',
                ),
          ],
        ),
      if (fraction != null) '${(fraction * 100).floor()}%',
    ].join(' · ');
    final theme = Theme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final count = step == null ? 1 : PreparationStep.values.length;
    final active = step?.index ?? 0;
    double? fill(int index) {
      if (index < active) return 1;
      if (index > active) return 0;
      if (fraction != null) return fraction;
      if (!reduced) return null;
      return step == null ? 0 : 1;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(R.l),
      child: Semantics(
        label: title,
        value: detail,
        excludeSemantics: true,
        child: SizedBox(
          width: R.compactSheet,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (step == null) const WoodLoader() else const AlFrurqanLoader(),
              const SizedBox(height: R.xl),
              Row(
                spacing: R.xs,
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: LinearProgressIndicator(
                        minHeight: R.xs,
                        borderRadius: BorderRadius.circular(R.xs),
                        backgroundColor: theme.colorScheme.outline.withValues(
                          alpha: .45,
                        ),
                        color: theme.colorScheme.primary,
                        value: fill(i),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: R.l),
              Text(
                title,
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: R.xs),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

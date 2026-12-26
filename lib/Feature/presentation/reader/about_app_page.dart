import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import 'diagnostics.dart';
import 'diagnostics_view.dart';
import '../../../core/reader/design.dart';
import 'paper.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(R.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: R.canvas),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: R.l),
              const Center(child: BookEmblem()),
              const SizedBox(height: R.xl),
              Semantics(
                header: true,
                child: Text(
                  LocaleKeys.title.tr(context: context),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              for (final key in [
                LocaleKeys.aboutContent,
                LocaleKeys.aboutOffline,
              ]) ...[
                const SizedBox(height: R.xl),
                Text(
                  key.tr(context: context),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurface,
                    height: R.textHeight,
                  ),
                ),
              ],
              if (context.read<ReaderDiagnostics?>() != null) ...[
                const SizedBox(height: R.l),
                const VersionDetails(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

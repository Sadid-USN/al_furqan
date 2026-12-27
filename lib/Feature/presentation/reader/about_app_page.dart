import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/public_page.dart';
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
              const SizedBox(height: R.xl),
              const _PageLink(PublicPage.privacy),
              const SizedBox(height: R.s),
              const _PageLink(PublicPage.support),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const _PrivacyDialog(),
                ),
                child: Text(LocaleKeys.offlinePolicy.tr(context: context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageLink extends StatelessWidget {
  const _PageLink(this.page);
  final PublicPage page;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (page) {
      PublicPage.privacy => (
        Icons.privacy_tip_outlined,
        LocaleKeys.privacyPolicy,
      ),
      PublicPage.support => (
        Icons.support_agent_rounded,
        LocaleKeys.supportPage,
      ),
    };
    return OutlinedButton(
      onPressed: () async {
        final language = context.locale.languageCode;
        if (await page.open(language) || !context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: context.paper.page,
            title: Text(LocaleKeys.browserUnavailable.tr(context: context)),
            content: SelectableText(page.url(language).toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(LocaleKeys.close.tr(context: context)),
              ),
            ],
          ),
        );
      },
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: R.m),
          Expanded(child: Text(label.tr(context: context))),
          const Icon(Icons.open_in_new_rounded, size: R.icon),
        ],
      ),
    );
  }
}

class _PrivacyDialog extends StatelessWidget {
  const _PrivacyDialog();

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: context.paper.page,
    insetPadding: const EdgeInsets.all(R.l),
    title: Text(LocaleKeys.privacyPolicy.tr(context: context)),
    content: SingleChildScrollView(
      child: SelectableText(LocaleKeys.privacyBody.tr(context: context)),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(LocaleKeys.close.tr(context: context)),
      ),
    ],
  );
}

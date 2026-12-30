import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/public_page.dart';
import '../../../core/reader/design.dart';
import 'paper.dart';
import 'wood_surface.dart';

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
              const SizedBox(height: R.s),
              WoodAction(
                accent: false,
                icon: Icons.offline_pin_outlined,
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const WoodTheme(child: _PrivacyDialog()),
                ),
                label: LocaleKeys.offlinePolicy.tr(context: context),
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
    return WoodControl(
      accent: true,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(R.touch),
          foregroundColor: context.colors.woodOnKey,
          padding: const EdgeInsets.symmetric(horizontal: R.l, vertical: R.s),
          textStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontFamily: R.librarySerif,
            fontFamilyFallback: R.libraryFallback,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: hapticTap(() async {
          final language = context.locale.languageCode;
          if (await page.open(language) || !context.mounted) return;
          await showDialog<void>(
            context: context,
            builder: (context) => WoodTheme(
              child: AlertDialog(
                backgroundColor: context.colors.woodSheet,
                title: Text(LocaleKeys.browserUnavailable.tr(context: context)),
                content: SelectableText(page.url(language).toString()),
                actions: [
                  TextButton(
                    onPressed: hapticTap(() => Navigator.pop(context)),
                    child: Text(LocaleKeys.close.tr(context: context)),
                  ),
                ],
              ),
            ),
          );
        }),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: R.m),
            Expanded(child: Text(label.tr(context: context))),
            const Icon(Icons.open_in_new_rounded, size: R.icon),
          ],
        ),
      ),
    );
  }
}

class _PrivacyDialog extends StatelessWidget {
  const _PrivacyDialog();

  @override
  Widget build(BuildContext context) => AlertDialog(
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(R.radius),
      side: BorderSide(color: context.colors.woodEdge),
    ),
    backgroundColor: context.colors.woodSheet,
    insetPadding: const EdgeInsets.all(R.l),
    titlePadding: EdgeInsets.zero,
    title: WoodSurface(
      radius: 0,
      child: Padding(
        padding: const EdgeInsets.all(R.l),
        child: Text(
          LocaleKeys.privacyPolicy.tr(context: context),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: context.colors.woodInk,
            fontFamily: R.librarySerif,
            fontFamilyFallback: R.libraryFallback,
          ),
        ),
      ),
    ),

    content: SingleChildScrollView(
      child: SelectableText(LocaleKeys.privacyBody.tr(context: context)),
    ),
    actions: [
      WoodControl(
        accent: true,
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: context.colors.woodOnKey,
          ),
          onPressed: hapticTap(() => Navigator.pop(context)),
          child: Text(LocaleKeys.close.tr(context: context)),
        ),
      ),
    ],
  );
}

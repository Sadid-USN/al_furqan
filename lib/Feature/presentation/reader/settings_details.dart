import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import 'about_app_page.dart';
import 'audio_bloc.dart';
import 'reciters_view.dart';

enum SettingsSection { language, reciters, about }

String languageKey(Locale locale) =>
    locale == AppLocales.english ? LocaleKeys.english : LocaleKeys.russian;

class SettingsDetails extends StatelessWidget {
  const SettingsDetails(this.section, {super.key});
  final SettingsSection section;

  static Future<void> open(
    BuildContext context,
    SettingsSection section,
  ) async {
    final audio = context.read<QuranAudioBloc>();
    try {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => SettingsDetails(section)));
    } finally {
      if (section == SettingsSection.reciters && !audio.isClosed) {
        audio.add(StopPreview());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, view) = switch (section) {
      SettingsSection.language => (
        LocaleKeys.appLanguage,
        const _LanguageView(),
      ),
      SettingsSection.reciters => (LocaleKeys.reciters, const RecitersView()),
      SettingsSection.about => (LocaleKeys.aboutApp, const AboutView()),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title.tr(context: context)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: context.colors.onSurface,
      ),
      body: SafeArea(child: view),
    );
  }
}

class _LanguageView extends StatelessWidget {
  const _LanguageView();
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(R.l),
    children: [
      for (final locale in AppLocales.supported)
        Padding(
          padding: const EdgeInsets.only(bottom: R.s),
          child: Material(
            color: context.colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(R.radius),
              side: BorderSide(
                color: context.locale == locale
                    ? context.colors.primary
                    : context.colors.outline,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              selected: context.locale == locale,
              leading: Icon(
                Icons.translate_rounded,
                color: context.colors.primary,
              ),
              title: Text(languageKey(locale).tr(context: context)),
              trailing: Icon(
                context.locale == locale
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
              ),
              onTap: () async {
                if (context.locale != locale) await context.setLocale(locale);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ),
        ),
    ],
  );
}

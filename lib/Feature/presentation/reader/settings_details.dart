import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import 'about_app_page.dart';
import 'audio_bloc.dart';
import 'reciters_view.dart';

enum SettingsSection { language, reciters, about }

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
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _LanguageSearch(),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(R.l),
          child: Builder(
            builder: (c) => TextField(
              onChanged: (query) =>
                  c.read<_LanguageSearch>().add(_Query(query)),
              decoration: InputDecoration(
                hintText: MaterialLocalizations.of(context).searchFieldLabel,
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: context.colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(R.radius),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: BlocBuilder<_LanguageSearch, String>(
            builder: (c, query) {
              final matches = AppLocales.supported.where((locale) {
                final label = AppLocales.languageKey(locale).tr(context: c);
                return '${AppLocales.nativeName(locale)} $label ${locale.languageCode}'
                    .toLowerCase()
                    .contains(query);
              }).toList();
              if (matches.isEmpty) {
                return Center(child: Text(LocaleKeys.noMatches.tr(context: c)));
              }
              return ListView.builder(
                key: ValueKey(query),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(horizontal: R.l),
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final locale = matches[index];
                  final native = AppLocales.nativeName(locale);
                  final label = AppLocales.languageKey(locale)
                      .tr(context: context);
                  return Padding(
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
                        title: Text(native),
                        subtitle: label.toLowerCase() == native.toLowerCase()
                            ? null
                            : Text(label),
                        trailing: Icon(
                          context.locale == locale
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                        ),
                        onTap: () async {
                          if (context.locale != locale) {
                            await context.setLocale(locale);
                          }
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}

final class _Query {
  const _Query(this.value);
  final String value;
}

class _LanguageSearch extends Bloc<_Query, String> {
  _LanguageSearch() : super('') {
    on<_Query>((event, emit) => emit(event.value.trim().toLowerCase()));
  }
}

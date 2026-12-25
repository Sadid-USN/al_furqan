import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'reader_bloc.dart';
import 'settings_bloc.dart';
import 'failure_label.dart';

Future<void> showReaderSettings(BuildContext context) async {
  final reader = context.read<QuranReaderBloc>()..add(const Pin(true));
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (c) => BlocProvider(
          create: (_) => SettingsBloc(reader.repo)..add(ReadStorage()),
          child: const ReaderSettingsPage(),
        ),
      ),
    );
  } finally {
    if (!reader.isClosed) reader.add(const Pin(false));
  }
}

class ReaderSettingsPage extends StatelessWidget {
  const ReaderSettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bloc = context.read<SettingsBloc>();
    final state = context.watch<SettingsBloc>().state;
    final bytes = state.bytes;
    final size = bytes == null
        ? null
        : bytes > 0 && bytes < 100000
        ? LocaleKeys.cacheSmall.tr(context: context)
        : LocaleKeys.cacheSize.tr(
            context: context,
            args: [
              (bytes / 1000000)
                  .toStringAsFixed(bytes == 0 ? 0 : 1)
                  .replaceAll(
                    '.',
                    context.locale == AppLocales.russian ? ',' : '.',
                  ),
            ],
          );
    final busy = state.busy != null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: colors.onSurface,
        title: Text(LocaleKeys.settings.tr(context: context)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(R.l),
          children: [
            _Panel(
              icon: Icons.language_rounded,
              title: LocaleKeys.appLanguage,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Locale>(
                  isExpanded: true,
                  value: context.locale,
                  borderRadius: BorderRadius.circular(R.l),
                  dropdownColor: context.paper.page,
                  icon: Icon(Icons.expand_more_rounded, color: colors.primary),
                  items: [
                    for (final locale in AppLocales.supported)
                      DropdownMenuItem(
                        value: locale,
                        child: Text(
                          (locale == AppLocales.english
                                  ? LocaleKeys.english
                                  : LocaleKeys.russian)
                              .tr(context: context),
                        ),
                      ),
                  ],
                  onChanged: (locale) async {
                    if (locale != null && context.locale != locale) {
                      await context.setLocale(locale);
                    }
                  },
                ),
              ),
            ),
            _Panel(
              icon: Icons.menu_book_rounded,
              title: LocaleKeys.mushafChoice,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    LocaleKeys.mushafInfo.tr(context: context),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: R.m),
                  for (final id in Mushaf.supported)
                    Padding(
                      padding: const EdgeInsets.only(bottom: R.xs),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(R.m),
                        ),
                        selected: state.mushaf == id,
                        selectedColor: colors.primary,
                        selectedTileColor: colors.primary.withAlpha(20),
                        title: Text(
                          (id == Mushaf.id
                                  ? LocaleKeys.standardHafs
                                  : LocaleKeys.madinahHafs)
                              .tr(context: context),
                        ),
                        trailing: Icon(
                          state.mushaf == id
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                        ),
                        enabled: !busy,
                        onTap: () => bloc.add(
                          SwitchMushaf(
                            id,
                            context.read<QuranReaderBloc>().state.position.page,
                          ),
                        ),
                      ),
                    ),
                  if (state.busy is SwitchMushaf) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: R.s),
                    Text(LocaleKeys.loadMushaf.tr(context: context)),
                  ],
                ],
              ),
            ),
            _Panel(
              icon: Icons.storage_rounded,
              title: LocaleKeys.cacheTitle,
              detail: size,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    LocaleKeys.cacheNote.tr(context: context),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: R.l),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(R.touch),
                    ),
                    onPressed: busy || bytes == null || bytes == 0
                        ? null
                        : () => bloc.add(ClearTemporaryCache()),
                    icon: const Icon(Icons.cleaning_services_outlined),
                    label: Text(
                      (state.cleared
                              ? LocaleKeys.cacheDone
                              : LocaleKeys.cacheClear)
                          .tr(context: context),
                    ),
                  ),
                ],
              ),
            ),
            if (state.failure case final error?)
              Text(
                error.labelKey.tr(context: context),
                style: TextStyle(color: colors.error),
                textAlign: TextAlign.center,
              ),
            Text(
              LocaleKeys.credit.tr(context: context),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: context.paper.label),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.icon,
    required this.title,
    required this.child,
    this.detail,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: R.l),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.radius),
          side: BorderSide(color: colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(R.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: R.radius,
                    backgroundColor: colors.primary.withAlpha(20),
                    child: Icon(icon, color: colors.primary, size: R.icon),
                  ),
                  const SizedBox(width: R.m),
                  Expanded(
                    child: Text(
                      title.tr(context: context),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (detail != null)
                    Flexible(
                      child: Text(
                        detail!,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.primary),
                        textAlign: TextAlign.end,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: R.m),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

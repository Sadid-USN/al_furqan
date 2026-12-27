import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/assets.dart';
import '../../../core/localization.dart';
import 'diagnostics.dart';
import 'diagnostics_view.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'settings_details.dart';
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
              icon: Icons.translate_rounded,
              title: AppLocales.languageKey(context.locale),
              onTap: () =>
                  SettingsDetails.open(context, SettingsSection.language),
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
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Row(
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            'قٓ',
                            textDirection: TextDirection.rtl,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontFamily: ReaderAssets.hafs,
                              fontSize: R.tajweedEmblem,
                              fontWeight: FontWeight.normal,
                              color: context.tajweedEmblemInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: R.m),
                        Expanded(
                          child: Text(LocaleKeys.tajweed.tr(context: context)),
                        ),
                      ],
                    ),
                    value: context.select(
                      (QuranReaderBloc b) => b.state.position.tajweed,
                    ),
                    onChanged: (enabled) => context.read<QuranReaderBloc>().add(
                      SetTajweed(enabled),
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
              icon: Icons.spatial_audio_off_rounded,
              title: LocaleKeys.reciters,
              onTap: () =>
                  SettingsDetails.open(context, SettingsSection.reciters),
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
            if (kDebugMode && context.read<ReaderDiagnostics?>() != null)
              _Panel(
                icon: Icons.bug_report_outlined,
                title: LocaleKeys.diagnostics,
                onTap: () => openDiagnostics(context),
              ),
            _Panel(
              icon: Icons.info_outline_rounded,
              title: LocaleKeys.aboutApp,
              onTap: () => SettingsDetails.open(context, SettingsSection.about),
            ),
            const VersionDetails(),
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
    this.child,
    this.onTap,
    this.detail,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final Widget? child;
  final VoidCallback? onTap;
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
        child: InkWell(
          onTap: onTap,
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    if (onTap != null)
                      Icon(Icons.chevron_right_rounded, color: colors.primary),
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
                if (child case final content?) ...[
                  const SizedBox(height: R.m),
                  content,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

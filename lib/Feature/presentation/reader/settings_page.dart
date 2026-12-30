import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../common/assets.dart';
import '../../../core/localization.dart';
import 'diagnostics.dart';
import 'diagnostics_view.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'settings_details.dart';
import 'wood_surface.dart';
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
          child: const WoodTheme(child: ReaderSettingsPage()),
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
    final dark = context.select((QuranReaderBloc b) => b.state.position.dark);
    final bluetoothResume = context.select(
      (QuranReaderBloc b) => b.state.position.bluetoothResume,
    );
    void setBluetoothResume(bool enabled) =>
        context.read<QuranReaderBloc>().add(SetBluetoothResume(enabled));
    void toggleTheme() => context.read<QuranReaderBloc>().add(ToggleTheme());
    return Scaffold(
      appBar: WoodAppBar(title: LocaleKeys.settings.tr(context: context)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(R.l),
          children: [
            _Panel(
              icon: Icons.language_rounded,
              title: LocaleKeys.appLanguage,
              detail: AppLocales.languageKey(context.locale)
                  .tr(context: context),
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
                        ?.copyWith(color: colors.woodInk),
                  ),
                  const SizedBox(height: R.m),
                  for (final id in Mushaf.supported)
                    Padding(
                      padding: const EdgeInsets.only(bottom: R.s),
                      child: WoodOption(
                        selected: state.mushaf == id,
                        label:
                            (id == Mushaf.id
                                    ? LocaleKeys.standardHafs
                                    : LocaleKeys.madinahHafs)
                                .tr(context: context),
                        onTap: busy
                            ? null
                            : () => bloc.add(
                                SwitchMushaf(
                                  id,
                                  context
                                      .read<QuranReaderBloc>()
                                      .state
                                      .position
                                      .page,
                                ),
                              ),
                      ),
                    ),
                  WoodSwitchTile(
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
              icon: dark ? Icons.dark_mode_rounded : Icons.dark_mode_outlined,
              title: LocaleKeys.theme,
              trailing: Switch.adaptive(
                value: dark,
                activeTrackColor: colors.woodKey,
                inactiveTrackColor: colors.woodShade.withAlpha(145),
                inactiveThumbColor: colors.woodLight,
                onChanged: hapticSwitch((_) => toggleTheme()),
              ),
              onTap: toggleTheme,
            ),
            _Panel(
              icon: Icons.mic_none_rounded,
              title: LocaleKeys.reciters,
              onTap: () =>
                  SettingsDetails.open(context, SettingsSection.reciters),
            ),
            _Panel(
              icon: Icons.bluetooth_audio_rounded,
              title: LocaleKeys.bluetoothResume,
              trailing: Switch.adaptive(
                value: bluetoothResume,
                activeTrackColor: colors.woodKey,
                inactiveTrackColor: colors.woodShade.withAlpha(145),
                inactiveThumbColor: colors.woodLight,
                onChanged: hapticSwitch(setBluetoothResume),
              ),
              onTap: () => setBluetoothResume(!bluetoothResume),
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
                        ?.copyWith(color: colors.woodInk),
                  ),
                  const SizedBox(height: R.l),
                  WoodAction(
                    icon: Icons.cleaning_services_outlined,
                    label:
                        (state.cleared
                                ? LocaleKeys.cacheDone
                                : LocaleKeys.cacheClear)
                            .tr(context: context),
                    onPressed: busy || bytes == null || bytes == 0
                        ? null
                        : () => bloc.add(ClearTemporaryCache()),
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
    this.trailing,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final Widget? child, trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: R.s),
      child: WoodControl(
        card: true,
        child: InkWell(
          onTap: hapticTap(onTap),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: child == null ? R.l : R.s,
              vertical: trailing == null ? R.m : R.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: R.xl),
                  child: Row(
                    children: [
                      Icon(icon, color: colors.primary, size: R.icon),
                      const SizedBox(width: R.m),
                      Expanded(
                        flex: 2,
                        child: Text(
                          title.tr(context: context),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: colors.woodInk,
                                fontFamily: R.librarySerif,
                                fontFamilyFallback: R.libraryFallback,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      if (detail != null) ...[
                        const SizedBox(width: R.s),
                        Expanded(
                          child: Text(
                            detail!,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: colors.primary),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                      if (trailing != null)
                        trailing!
                      else if (onTap != null)
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.primary,
                        ),
                    ],
                  ),
                ),
                if (child case final content?) ...[
                  const SizedBox(height: R.m),
                  Material(
                    color: colors.woodSheet,
                    borderRadius: BorderRadius.circular(R.m),
                    child: Padding(
                      padding: const EdgeInsets.all(R.s),
                      child: content,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

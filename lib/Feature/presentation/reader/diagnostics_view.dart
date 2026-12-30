import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';
import 'failure_label.dart';
import 'diagnostics.dart';

Future<void> openDiagnostics(BuildContext context) {
  final log = context.read<ReaderDiagnostics>();
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (c) => Scaffold(
        backgroundColor: const TalkerScreenTheme().backgroundColor,
        body: TalkerScreen(
          talker: log,
          appBarTitle: LocaleKeys.diagnostics.tr(context: c),
          isLogsExpanded: false,
        ),
        bottomNavigationBar: BlocProvider(
          create: (_) => ServerCheckBloc(c.read<ReaderRepository>(), log),
          child: const _ServerCheckButton(),
        ),
      ),
    ),
  );
}

final class CheckServer {}

typedef ServerCheckState = ({bool busy, int? count, Failure? failure});

class ServerCheckBloc extends Bloc<CheckServer, ServerCheckState> {
  ServerCheckBloc(ReaderRepository repo, ReaderDiagnostics log)
    : super((busy: false, count: null, failure: null)) {
    on<CheckServer>((event, emit) async {
      if (state.busy) return;
      emit((busy: true, count: null, failure: null));
      try {
        final count = await repo.checkServer();
        emit((busy: false, count: count, failure: null));
      } on Failure catch (e) {
        if (e != Failure.cancelled) log.recordException(e);
        emit((busy: false, count: null, failure: e));
      }
    });
  }
}

class _ServerCheckButton extends StatelessWidget {
  const _ServerCheckButton();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ServerCheckBloc>().state;
    final result =
        state.failure?.labelKey.tr(context: context) ??
        (state.count == null
            ? null
            : LocaleKeys.serverOk.tr(
                context: context,
                args: ['${state.count}'],
              ));
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(horizontal: R.l, vertical: R.s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (result != null)
            Semantics(
              liveRegion: true,
              child: Text(
                result,
                textAlign: TextAlign.center,
                style: TextStyle(color: const TalkerScreenTheme().textColor),
              ),
            ),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: const TalkerScreenTheme().textColor,
              disabledForegroundColor: const TalkerScreenTheme().textColor,
            ),
            onPressed: hapticTap(
              state.busy
                  ? null
                  : () => context.read<ServerCheckBloc>().add(CheckServer()),
            ),
            icon: state.busy
                ? SizedBox.square(
                    dimension: R.l,
                    child: CircularProgressIndicator(
                      strokeWidth: R.rule,
                      color: const TalkerScreenTheme().textColor,
                    ),
                  )
                : const Icon(Icons.network_check_rounded),
            label: Text(LocaleKeys.checkServer.tr(context: context)),
          ),
        ],
      ),
    );
  }
}

class VersionDetails extends HookWidget {
  const VersionDetails({super.key});

  static const taps = 5;
  static const interval = Duration(seconds: 1);

  @override
  Widget build(BuildContext context) {
    final info = useFuture(useMemoized(() => PackageInfo.fromPlatform())).data;
    final clock = useMemoized(Stopwatch.new);
    final count = useRef(0);
    return Center(
      child: TextButton(
        style: TextButton.styleFrom(minimumSize: const Size(R.touch, R.touch)),
        onPressed: hapticTap(
          !kDebugMode || context.read<ReaderDiagnostics?>() == null
              ? null
              : () {
                  if (clock.elapsed > interval) count.value = 0;
                  clock
                    ..reset()
                    ..start();
                  if (++count.value == taps) {
                    count.value = 0;
                    openDiagnostics(context);
                  }
                },
        ),
        child: Text(
          info == null
              ? LocaleKeys.title.tr(context: context)
              : LocaleKeys.appVersion.tr(
                  context: context,
                  args: ['${info.version} (${info.buildNumber})'],
                ),
        ),
      ),
    );
  }
}

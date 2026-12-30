import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../../core/reader/haptics.dart';
import '../../domain/reader/reader.dart';
import 'audio_bloc.dart';
import 'download_bloc.dart';
import 'failure_label.dart';
import 'wood_surface.dart';

sealed class BannerEvent {}

class NetworkChanged extends BannerEvent {
  NetworkChanged(this.offline);
  final bool offline;
}

class PlaybackError extends BannerEvent {
  PlaybackError(this.error);
  final Failure error;
}

class DismissBanner extends BannerEvent {}

class PlaybackBannerBloc extends Bloc<BannerEvent, Failure?> {
  PlaybackBannerBloc(Stream<bool>? offline) : super(null) {
    on<BannerEvent>((event, emit) {
      Failure? notice;
      switch (event) {
        case NetworkChanged(:final offline):
          _offline = offline;
          if (!offline && state != Failure.offline) return;
          notice = offline ? Failure.offline : null;
        case PlaybackError(:final error):
          notice =
              _offline &&
                  (error == Failure.audio || error == Failure.unavailable)
              ? Failure.offline
              : error;
        case DismissBanner():
          notice = null;
      }
      _timer?.cancel();
      emit(notice);
      if (notice != null) {
        _timer = Timer(R.autoHide, () => add(DismissBanner()));
      }
    });
    _network = offline?.distinct().listen(
      (offline) => add(NetworkChanged(offline)),
      onError: (Object e, StackTrace st) => addError(e, st),
    );
  }

  bool _offline = false;
  Timer? _timer;
  StreamSubscription<bool>? _network;
  @override
  Future<void> close() async {
    _timer?.cancel();
    await _network?.cancel();
    await super.close();
  }
}

class PlaybackBanner extends StatelessWidget {
  const PlaybackBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlaybackBannerBloc>();
    return MultiBlocListener(
      listeners: [
        BlocListener<QuranAudioBloc, AudioState>(
          listenWhen: (a, b) =>
              a.error != b.error && b.error != null && b.preview == null,
          listener: (_, s) => bloc.add(PlaybackError(s.error!)),
        ),
        BlocListener<DownloadBloc, DownloadState>(
          listenWhen: (a, b) =>
              a.failure != b.failure && b.failure != null && !b.wifiRequired,
          listener: (_, s) => bloc.add(PlaybackError(s.failure!)),
        ),
      ],
      child: BlocBuilder<PlaybackBannerBloc, Failure?>(
        builder: (context, error) {
          final offline = error == Failure.offline;
          final ink = context.colors.woodInk;
          return AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : R.turn,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, -1), end: Offset.zero)
                    .animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            ),
            child: error == null
                ? const SizedBox.shrink()
                : Padding(
                    key: ValueKey(error),
                    padding: const EdgeInsets.symmetric(
                      horizontal: R.m,
                      vertical: R.s,
                    ),
                    child: Material(
                      elevation: R.s,
                      borderRadius: BorderRadius.circular(R.radius),
                      child: WoodSurface(
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            children: [
                              const SizedBox(width: R.l),
                              Icon(
                                offline
                                    ? Icons.wifi_off_rounded
                                    : Icons.info_outline_rounded,
                                color: ink,
                              ),
                              const SizedBox(width: R.m),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: R.m,
                                  ),
                                  child: Text(
                                    (offline
                                            ? LocaleKeys.noInternet
                                            : error.labelKey)
                                        .tr(context: context),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(color: ink),
                                  ),
                                ),
                              ),
                              CloseButton(
                                color: ink,
                                onPressed: hapticTap(
                                  () => bloc.add(DismissBanner()),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

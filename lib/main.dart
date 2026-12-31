import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'Feature/presentation/reader/voice_names.dart';
import 'Feature/presentation/reader/verse_history_bloc.dart';
import 'Feature/domain/reader/verse_dictation.dart';
import 'Feature/data/reader/system_dictation.dart';

import 'package:material_ui/material_ui.dart';

import 'Feature/presentation/reader/diagnostics.dart';
import 'Feature/presentation/reader/playback_banner.dart';
import 'Feature/data/reader/player.dart';
import 'Feature/data/reader/media_controls.dart';
import 'Feature/data/reader/listening_store.dart';
import 'Feature/data/reader/audio_library.dart';
import 'Feature/presentation/reader/download_bloc.dart';
import 'Feature/data/reader/storage.dart';
import 'Feature/data/reader/sync.dart';
import 'Feature/data/reader/foundation_repository.dart';
import 'Feature/domain/reader/audio.dart';
import 'Feature/domain/reader/reader.dart';
import 'Feature/presentation/reader/reader_session.dart';
import 'Feature/presentation/reader/reader_bloc.dart';
import 'Feature/presentation/reader/quran_reader_page.dart';
import 'common/assets.dart';
import 'core/extensions/dio_extension.dart';
import 'core/reader/design.dart';
import 'core/localization.dart';
import 'core/reader/foundation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  EasyLocalization.logger.enableBuildModes = [];
  await EasyLocalization.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      ReaderAssets.font,
    ], await rootBundle.loadString(ReaderAssets.license));
    yield LicenseEntryWithLineBreaks([
      ReaderAssets.quoteFont,
    ], await rootBundle.loadString(ReaderAssets.quoteLicense));
  });
  final diagnostics = ReaderDiagnostics();
  Bloc.observer = diagnostics.observerForBlocs;
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    diagnostics.recordException(details.exception);
    previousFlutterError?.call(details);
  };
  final dispatcher = WidgetsBinding.instance.platformDispatcher;
  final previousError = dispatcher.onError;
  dispatcher.onError = (error, stack) {
    diagnostics.recordException(error);
    return previousError?.call(error, stack) ?? false;
  };
  final api = FoundationApi(
    DioX.setupDio(
      serverUrl: FoundationApi.base(FoundationApi.endpoint),
      interceptors: [diagnostics.networkLogger()],
    ),
  );
  final store = SqliteStore();
  final media = await ReaderMediaControls.initialize();
  final sync = ContentSync(api, store);
  final repository = FoundationRepository(
    api,
    store,
    sync: sync,
    reconnect: Connectivity().onConnectivityChanged.where(
      (states) => states.any((s) => s != ConnectivityResult.none),
    ),
  );
  final player = ReaderPlayer(
    logger: diagnostics.networkLogger(),
    prepareBluetooth: media?.prepareBluetooth,
  );
  final session = ReaderSession(
    repository,
    player,
    media: media,
    store: LocalListeningStore(store),
    configureBluetooth: media?.configureBluetooth,
  );
  final dictation = SystemDictation();
  media?.bindBluetooth(
    (routed) => session.playOnBluetooth(
      () async => !dictation.active && await routed(),
    ),
  );
  runApp(
    RepositoryProvider.value(
      value: diagnostics,
      child: MyApp(
        verseHistory: LocalVerseHistory(store),
        dictation: dictation,
        offline: Connectivity().onConnectivityChanged.map(
          (states) => states.contains(ConnectivityResult.none),
        ),
        session: session,
        repository: repository,
        createPlayer: () => player,
        library: LocalAudioLibrary(
          sync,
          http: Dio()..interceptors.add(diagnostics.networkLogger()),
        ),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.repository,
    required this.createPlayer,
    this.library,
    this.dictation,
    this.verseHistory,
    this.session,
    this.media,
    this.listening,
    this.offline,
    this.startLocale,
  });
  final Locale? startLocale;
  final ReaderRepository repository;
  final AudioLibrary? library;
  final VerseDictation? dictation;
  final VerseHistoryStore? verseHistory;
  final Stream<bool>? offline;
  final ReaderSession? session;
  final MediaControls? media;
  final ListeningStore? listening;
  final Recitation Function() createPlayer;
  @override
  Widget build(BuildContext context) => RepositoryProvider<ReaderRepository>(
    create: (_) => repository,
    dispose: (r) => r.close(),
    child: RepositoryProvider<VerseDictation>(
      create: (_) => dictation ?? SystemDictation(),
      child: RepositoryProvider<ReaderSession>(
        create: (_) =>
            session ??
            ReaderSession(
              repository,
              createPlayer(),
              media: media,
              store: listening,
            ),
        dispose: (session) => session.close(),
        child: Builder(
          builder: (context) {
            final current = context.read<ReaderSession>();
            return MultiBlocProvider(
              providers: [
                BlocProvider.value(value: current.reader),
                BlocProvider.value(value: current.audio),
                BlocProvider.value(value: current.guard),
                BlocProvider(create: (_) => VoiceNamesBloc(repository)),
                BlocProvider(create: (_) => PlaybackBannerBloc(offline)),
                BlocProvider(create: (_) => VerseHistoryBloc(verseHistory)),
                BlocProvider(create: (_) => DownloadBloc(library, repository)),
              ],
              child: EasyLocalization(
                supportedLocales: AppLocales.supported,
                path: ReaderAssets.translations,
                startLocale:
                    startLocale ??
                    AppLocales.forDevice(
                      WidgetsBinding.instance.platformDispatcher.locales,
                    ),
                fallbackLocale: AppLocales.english,
                child: const ReaderApp(),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class ReaderApp extends HookWidget {
  const ReaderApp({super.key});
  @override
  Widget build(BuildContext context) {
    final language = context.locale.languageCode;
    useEffect(() {
      context.read<VoiceNamesBloc>().add(VoiceLanguage(language));
      return null;
    }, [language]);
    return BlocBuilder<QuranReaderBloc, ReaderState>(
      buildWhen: (a, b) => a.position.dark != b.position.dark,
      builder: (_, state) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        localizationsDelegates: [
          AppLocales.directional,
          // Use the app's Material and Cupertino delegates with English fallback.
          EasyLocalization.of(context)!.delegate,
          ...GlobalMaterialLocalizations.delegates,
          ...AppLocales.delegates,
        ],
        onGenerateTitle: (c) => LocaleKeys.title.tr(context: c),
        theme: readingTheme(false),
        darkTheme: readingTheme(true),
        themeMode: state.position.dark ? ThemeMode.dark : ThemeMode.light,
        home: const QuranReaderPage(),
      ),
    );
  }
}

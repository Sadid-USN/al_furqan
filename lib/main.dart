import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'Feature/data/reader/player.dart';
import 'Feature/data/reader/storage.dart';
import 'Feature/data/reader/sync.dart';
import 'Feature/data/reader/foundation_repository.dart';
import 'Feature/domain/reader/audio.dart';
import 'Feature/domain/reader/reader.dart';
import 'Feature/presentation/reader/audio_bloc.dart';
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
  });
  final api = FoundationApi(
    DioX.setupDio(
      serverUrl: FoundationApi.base(FoundationApi.endpoint),
      interceptors: const [],
    ),
  );
  final store = SqliteStore();
  runApp(
    MyApp(
      repository: FoundationRepository(
        api,
        store,
        sync: ContentSync(api, store),
        reconnect: Connectivity().onConnectivityChanged.where(
          (states) => states.any((s) => s != ConnectivityResult.none),
        ),
      ),
      createPlayer: ReaderPlayer.new,
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.repository,
    required this.createPlayer,
    this.startLocale = AppLocales.english,
  });
  final Locale startLocale;
  final ReaderRepository repository;
  final Recitation Function() createPlayer;
  @override
  Widget build(BuildContext context) => RepositoryProvider<ReaderRepository>(
    create: (_) => repository,
    dispose: (r) => r.close(),
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              QuranReaderBloc(ReadPage(repository), timeout: R.autoHide)
                ..add(OpenReader()),
        ),
        BlocProvider(create: (_) => QuranAudioBloc(repository, createPlayer())),
      ],
      child: EasyLocalization(
        supportedLocales: AppLocales.supported,
        path: ReaderAssets.translations,
        startLocale: startLocale,
        fallbackLocale: AppLocales.english,
        child: const ReaderApp(),
      ),
    ),
  );
}

class ReaderApp extends StatelessWidget {
  const ReaderApp({super.key});
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranReaderBloc, ReaderState>(
      buildWhen: (a, b) => a.position.dark != b.position.dark,
      builder: (_, state) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        localizationsDelegates: [
          ...context.localizationDelegates,
          ...GlobalMaterialLocalizations.delegates,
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

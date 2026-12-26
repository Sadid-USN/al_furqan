import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:talker/talker.dart';
import 'package:talker_bloc_logger/talker_bloc_logger.dart';
import 'package:talker_dio_logger/dio_logs.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';

import '../../domain/reader/reader.dart';
import 'audio_bloc.dart';
import 'download_bloc.dart';
import 'reader_bloc.dart';
import 'reciters_bloc.dart';
import 'settings_bloc.dart';

/// Keep only small, allowlisted summaries. Plugin log objects retain the
/// complete request/response, BLoC or transition even with printing disabled.
class ReaderDiagnostics extends Talker {
  ReaderDiagnostics()
    : super(
        settings: TalkerSettings(
          useConsoleLogs: kDebugMode,
          maxHistoryItems: 300,
        ),
      );

  TalkerBlocObserver get observerForBlocs => _Observer(this);
  TalkerDioLogger networkLogger() => TalkerDioLogger(
    talker: this,
    settings: const TalkerDioLoggerSettings(
      printRequestData: false,
      printResponseData: false,
      printResponseMessage: false,
      printErrorHeaders: false,
      printErrorData: false,
      printErrorMessage: false,
      printResponseTime: true,
    ),
  );

  static String _request(RequestOptions request) {
    const routes = {
      'chapters',
      'translations',
      'tafsirs',
      'recitations',
      'sync',
      'pages',
      'reminder',
    };
    final parts = request.uri.pathSegments;
    final action =
        parts.where(routes.contains).firstOrNull ??
        (request.responseType == ResponseType.stream ? 'audio' : 'request');
    const methods = {'GET', 'POST', 'HEAD', 'PUT', 'PATCH', 'DELETE'};
    return '${methods.contains(request.method) ? request.method : 'HTTP'} $action';
  }

  static String _state(Object? state) => switch (state) {
    ReaderState s =>
      'reader ${s.ready ? "ready" : "loading"} ${s.storageError ? "storage" : s.menuError?.name ?? s.reverseError?.name ?? s.errors.values.firstOrNull?.name ?? ""}'
          .trim(),
    AudioState s => 'audio ${s.error?.name ?? s.status.name}',
    DownloadState s =>
      'download ${s.failure?.name ?? s.busy?.runtimeType ?? "idle"}',
    SettingsState s =>
      'settings ${s.failure?.name ?? s.busy?.runtimeType ?? "idle"}',
    RecitersState s =>
      'reciters ${s.failure?.name ?? (s.loading ? "loading" : "ready")}',
    _ => state.runtimeType.toString(),
  };

  void recordException(Object error) {
    final kind = switch (error) {
      DioException e => 'DioException ${e.type.name}',
      Failure e => 'Failure.${e.name}',
      _ => error.runtimeType.toString(),
    };
    super.logCustom(
      TalkerLog(kind, key: TalkerKey.exception, logLevel: LogLevel.error),
    );
  }

  @override
  void logCustom(TalkerLog log) {
    var key = log.key;
    late final String message;
    switch (log) {
      case DioRequestLog():
        message = _request(log.requestOptions);
      case DioResponseLog():
        final code = log.response.statusCode;
        if ((code ?? 0) >= 400) key = TalkerKey.httpError;
        message =
            '${_request(log.response.requestOptions)} $code · ${log.responseTime} ms';
      case DioErrorLog():
        final e = log.dioException;
        if (e.type != DioExceptionType.cancel) recordException(e);
        message =
            '${_request(e.requestOptions)} ${e.response?.statusCode ?? ""} ${e.type.name} · ${log.responseTime} ms';
      case BlocStateLog():
        final change = log.transition;
        message =
            '${log.bloc.runtimeType} · ${change.event.runtimeType}\n${_state(change.currentState)} → ${_state(change.nextState)}';
      case BlocEventLog():
        message = '${log.bloc.runtimeType} · ${log.event.runtimeType}';
      case BlocCreateLog():
        message = '${log.bloc.runtimeType} created';
      case BlocCloseLog():
        message = '${log.bloc.runtimeType} closed';
      default:
        return;
    }
    super.logCustom(TalkerLog(message, key: key));
  }
}

class _Observer extends TalkerBlocObserver {
  final ReaderDiagnostics log;
  _Observer(this.log)
    : super(
        talker: log,
        settings: const TalkerBlocLoggerSettings(
          printEventFullData: false,
          printStateFullData: false,
          printCreations: true,
          printClosings: true,
        ),
      );

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    if (error is Exception) log.recordException(error);
    super.onError(
      bloc,
      error is Failure ? error.name : error.runtimeType.toString(),
      StackTrace.empty,
    );
  }
}

import 'dart:async';

import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/diagnostics_view.dart';
import 'package:al_furqan/Feature/presentation/reader/diagnostics.dart';
import 'package:al_furqan/Feature/presentation/reader/reader_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talker/talker.dart';

const privateValue = 'private-fixture';

class _Sample extends Bloc<String, ReaderState> {
  void fail() =>
      addError(Exception(privateValue), StackTrace.fromString(privateValue));

  _Sample() : super(const ReaderState()) {
    on<String>((event, emit) => emit(ReaderState(ready: true, query: event)));
  }
}

class _CheckRepository extends Fake implements ReaderRepository {
  final pending = Completer<int>();
  int calls = 0;

  @override
  Future<int> checkServer() {
    calls++;
    return pending.future;
  }
}

void main() {
  test(
    'manual check ignores duplicate taps and reports the actual count',
    () async {
      final repo = _CheckRepository();
      final bloc = ServerCheckBloc(repo, ReaderDiagnostics());
      addTearDown(bloc.close);
      bloc
        ..add(CheckServer())
        ..add(CheckServer());
      await bloc.stream.firstWhere((s) => s.busy);
      final result = bloc.stream.firstWhere((s) => !s.busy);
      repo.pending.complete(12);
      expect((await result).count, 12);
      expect(repo.calls, 1);
    },
  );

  test(
    'manual check records a sanitized failure without fake responses',
    () async {
      final repo = _CheckRepository();
      final log = ReaderDiagnostics();
      final bloc = ServerCheckBloc(repo, log);
      addTearDown(bloc.close);
      bloc.add(CheckServer());
      await bloc.stream.firstWhere((s) => s.busy);
      final result = bloc.stream.firstWhere((s) => !s.busy);
      repo.pending.completeError(Failure.offline);
      expect((await result).failure, Failure.offline);
      expect(log.history.single.key, TalkerKey.exception);
    },
  );
  test('HTTP diagnostics never retain headers, URLs, bodies or errors', () async {
    final log = ReaderDiagnostics();
    final client = Dio()
      ..interceptors.add(log.networkLogger())
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (request.method == 'POST') {
              handler.reject(
                DioException(
                  requestOptions: request,
                  message: privateValue,
                  error: privateValue,
                ),
                true,
              );
            } else {
              handler.resolve(
                Response(
                  requestOptions: request,
                  statusCode: 403,
                  data: privateValue,
                ),
                true,
              );
            }
          },
        ),
      );
    addTearDown(client.close);
    final url =
        'https://example.org/reader/production/sync/$privateValue?token=$privateValue';
    await client.get<String>(
      url,
      options: Options(headers: {'x-sync-checkpoint': privateValue}),
    );
    await expectLater(
      client.post<String>(url, data: privateValue),
      throwsA(isA<DioException>()),
    );
    expect(log.history.map((e) => e.key), [
      TalkerKey.httpRequest,
      TalkerKey.httpError,
      TalkerKey.httpRequest,
      TalkerKey.exception,
      TalkerKey.httpError,
    ]);
    expect(log.history[1].message, contains('GET sync 403'));
    for (final e in log.history) {
      expect(e.runtimeType, TalkerLog);
      expect(e.generateTextMessage(), isNot(contains(privateValue)));
    }
  });

  test('BLoC log only retains state summaries and exception types', () async {
    final previous = Bloc.observer;
    addTearDown(() => Bloc.observer = previous);
    final log = ReaderDiagnostics();
    Bloc.observer = log.observerForBlocs;
    final bloc = _Sample()..add(privateValue);
    await bloc.stream.first;
    bloc.fail();
    await bloc.close();
    expect(
      log.history.map((e) => e.key),
      containsAll([
        TalkerKey.blocCreate,
        TalkerKey.blocEvent,
        TalkerKey.blocTransition,
        TalkerKey.exception,
        TalkerKey.error,
        TalkerKey.blocClose,
      ]),
    );
    final text = log.history.map((e) => e.generateTextMessage()).join();
    expect(text, contains('reader loading → reader ready'));
    expect(text, isNot(contains(privateValue)));
    log.cleanHistory();
    expect(log.history, isEmpty);
  });
}

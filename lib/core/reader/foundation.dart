import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../Feature/domain/reader/reader.dart';

class FoundationApi {
  static const endpoint = String.fromEnvironment(
    'READER_URL',
    defaultValue: 'https://162.243.53.45/reader/production/',
  );
  static String base(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !RegExp(r'^/reader/(prelive|production)/$').hasMatch(uri.path)) {
      return '';
    }
    return uri.toString();
  }

  static const concurrency = 3;
  FoundationApi(this.client);
  final Dio client;
  final _active = <String, ({CancelToken cancel, Future<String> response})>{};
  final _waiting = Queue<Completer<void>>();
  int _running = 0;
  bool _closed = false;

  Future<String> get(
    String path, {
    String? checkpoint,
    ProgressCallback? onReceive,
  }) {
    if (client.options.baseUrl.isEmpty) throw Failure.configuration;
    if (_closed) throw Failure.cancelled;
    final token = CancelToken();
    return (_active[path] ??= (
      cancel: token,
      response: _fetch(path, token, checkpoint, onReceive).whenComplete(() {
        if (_active[path]?.cancel == token) _active.remove(path);
      }),
    )).response;
  }

  Future<String> _fetch(
    String path,
    CancelToken token,
    String? checkpoint,
    ProgressCallback? onReceive,
  ) async {
    if (_running >= concurrency) {
      final ready = Completer<void>();
      _waiting.add(ready);
      await ready.future;
    } else {
      _running++;
    }
    try {
      for (int attempt = 0; ; attempt++) {
        if (token.isCancelled) throw Failure.cancelled;
        Duration? delay;
        Failure problem;
        try {
          final result = await client.get<String>(
            path,
            cancelToken: token,
            onReceiveProgress: onReceive,
            options: Options(
              followRedirects: false,
              headers: {'x-sync-checkpoint': ?checkpoint},
              receiveTimeout: const Duration(seconds: 90),
              responseType: ResponseType.plain,
              validateStatus: (_) => true,
            ),
          );
          final status = result.statusCode ?? 0;
          if (status == 200 && result.data != null) return result.data!;
          if (status == 401 || status == 403) throw Failure.access;
          if (status == 404) throw Failure.unavailable;
          if (status < 500 && status != 429) throw Failure.invalid;
          problem = status == 429 ? Failure.busy : Failure.server;
          final after = result.headers.value('retry-after');
          if (after != null) {
            final seconds = int.tryParse(after);
            try {
              delay = seconds != null
                  ? Duration(seconds: seconds)
                  : HttpDate.parse(after).difference(DateTime.now());
            } on HttpException {
              throw problem;
            }
          }
        } on DioException catch (e) {
          if (CancelToken.isCancel(e)) throw Failure.cancelled;
          if (e.type == DioExceptionType.badCertificate ||
              e.error is TlsException) {
            throw Failure.secureConnection;
          }
          problem = _connectionFailure(e.requestOptions.uri.host);
        }
        if (attempt >= 2 || (delay?.inSeconds ?? 0) > 8) throw problem;
        await Future.any([
          Future<void>.delayed(delay ?? Duration(milliseconds: 400 << attempt)),
          token.whenCancel,
        ]);
      }
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }

  static Failure _connectionFailure(String host) {
    final address = InternetAddress.tryParse(host);
    if (host == 'localhost' || address?.isLoopback == true) {
      return Failure.localUsb;
    }
    if (address?.type == InternetAddressType.IPv4) {
      final bytes = address!.rawAddress;
      if (bytes[0] == 10 ||
          (bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31) ||
          (bytes[0] == 192 && bytes[1] == 168)) {
        return Failure.localNetwork;
      }
    }
    return Failure.offline;
  }

  void cancelPagesExcept(int n) {
    _active.removeWhere((path, job) {
      if (!path.startsWith('pages/')) return false;
      if (((int.tryParse(path.split('/').last) ?? 0) - n).abs() <= 1) {
        return false;
      }
      job.cancel.cancel();
      return true;
    });
  }

  void close() {
    _closed = true;
    for (final item in _active.values) {
      item.cancel.cancel();
    }
    client.close(force: true);
  }
}

import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../domain/reader/audio.dart';
import 'recording_files.dart';
import '../../domain/reader/reader.dart';

class ReaderPlayer implements Recitation {
  final _player = AudioPlayer();
  final _http = Dio(
    BaseOptions(
      followRedirects: false,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  final _status = StreamController<Playback>.broadcast();
  late final StreamSubscription<PlayerState> _events;
  late final StreamSubscription<PlayerException> _errors;
  ReaderPlayer() {
    _events = _player.playerStateStream.listen((s) {
      _status.add(switch (s.processingState) {
        ProcessingState.completed => Playback.ended,
        ProcessingState.idle => Playback.idle,
        ProcessingState.buffering ||
        ProcessingState.loading => Playback.loading,
        ProcessingState.ready => s.playing ? Playback.playing : Playback.paused,
      });
    });
    _errors = _player.errorStream.listen((_) => _status.add(Playback.failed));
  }
  @override
  Stream<Playback> get status => _status.stream;
  @override
  Stream<Duration> get position => _player.positionStream;
  @override
  Duration? get duration => _player.duration;

  @override
  Future<void> download(Recording track) async {
    try {
      final dest = await RecordingFiles.file(track);
      if (await dest.exists()) return;
      await dest.parent.create(recursive: true);
      final partial = File('${dest.path}.part');
      final response = await _http.downloadUri(track.url, partial.path);
      final length = int.tryParse(
        response.headers.value('content-length') ?? '',
      );
      final bytes = await partial.length();
      final header = await partial.openRead(0, 3).first;
      if (response.statusCode != 200 ||
          bytes < 4 ||
          length != null && length != bytes ||
          !(String.fromCharCodes(header) == 'ID3' ||
              header[0] == 255 && header[1] & 224 == 224)) {
        throw Failure.audio;
      }
      await partial.rename(dest.path);
    } on DioException {
      throw Failure.offline;
    } on FileSystemException {
      throw Failure.storage;
    } on StateError {
      throw Failure.audio;
    } on PlatformException {
      throw Failure.storage;
    }
  }

  @override
  Future<void> start(Recording track) async {
    await _player.stop();
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    final file = await RecordingFiles.file(track);
    if (await file.exists()) {
      await _player.setFilePath(file.path);
    } else {
      await _player.setAudioSource(_CdnSource(_http, track.url));
    }
    await resume();
  }

  @override
  Future<void> resume() async {
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    }
    unawaited(
      _player.play().catchError((Object e) {
        if (!_status.isClosed) _status.add(Playback.failed);
      }),
    );
  }

  @override
  Future<void> speed(double value) => _player.setSpeed(value);
  @override
  Future<void> repeat(bool value) =>
      _player.setLoopMode(value ? LoopMode.one : LoopMode.off);
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> seek(Duration value) => _player.seek(value);
  @override
  Future<void> dispose() async {
    _http.close(force: true);
    await _events.cancel();
    await _errors.cancel();
    await _player.dispose();
    await _status.close();
  }
}

// Keep redirect policy on the same HTTP client for streaming and downloads.
// just_audio 0.10 exposes byte-range streaming through its experimental API.
// ignore: experimental_member_use
class _CdnSource extends StreamAudioSource {
  _CdnSource(this.http, this.url);
  final Dio http;
  final Uri url;
  @override
  // ignore: experimental_member_use
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final result = await http.getUri<ResponseBody>(
      url,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          if (start != null)
            'Range': 'bytes=$start-${end == null ? '' : end - 1}',
        },
      ),
    );
    final length = int.tryParse(result.headers.value('content-length') ?? '');
    final range = result.headers.value('content-range');
    final partial = result.statusCode == 206;
    final match = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$').firstMatch(range ?? '');
    if (partial && (match == null || int.parse(match[1]!) != (start ?? 0)) ||
        !partial && result.statusCode != 200) {
      await result.data?.stream.listen(null).cancel();
      throw Failure.audio;
    }
    // ignore: experimental_member_use
    return StreamAudioResponse(
      rangeRequestsSupported:
          partial || result.headers.value('accept-ranges') == 'bytes',
      sourceLength: partial ? int.parse(match![3]!) : length,
      contentLength: length,
      offset: partial ? start : null,
      stream: result.data!.stream,
      contentType: 'audio/mpeg',
    );
  }
}

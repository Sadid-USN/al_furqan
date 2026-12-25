import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'contract.dart';
import 'recording_files.dart';
import 'sync.dart';

class LocalAudioLibrary implements AudioLibrary, AudioStorage {
  LocalAudioLibrary(
    this.sync, {
    Dio? http,
    Future<Directory> Function()? directory,
  }) : _http = http ?? Dio(),
       _root = directory ?? RecordingFiles.rootDirectory {
    _http.options
      ..followRedirects = false
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 30);
  }

  final ContentSync sync;
  final Dio _http;
  final Future<Directory> Function() _root;
  CancelToken? _token;
  static final _name = RegExp(r'^[0-9]+-([0-9]+)-[0-9]+-.+\.mp3$');
  Resource _resource(int id) => (group: 'recitations', id: identifier(id));
  String _key(int id) => 'qf:voice:${sync.scope(_resource(id))}';

  static const _disk = MethodChannel('al_furqan/storage');

  bool _unmetered(List<ConnectivityResult> routes) =>
      routes.contains(ConnectivityResult.wifi) ||
      routes.contains(ConnectivityResult.ethernet);

  @override
  Future<bool> wifi() =>
      _guard(() async => _unmetered(await Connectivity().checkConnectivity()));

  @override
  Stream<bool> get wifiChanges =>
      Connectivity().onConnectivityChanged.map(_unmetered).distinct();

  @override
  Future<AudioSpace> space() => _guard(() async {
    final disk = await _disk.invokeListMethod<int>('capacity');
    if (disk == null ||
        disk.length != 2 ||
        disk.last <= 0 ||
        disk.first < 0 ||
        disk.first > disk.last) {
      throw Failure.storage;
    }
    final root = await _root();
    final sizes = <AudioKey, int>{};
    if (await root.exists()) {
      await for (final file in root.list(recursive: true, followLinks: false)) {
        if (file is! File) continue;
        final match = _name.firstMatch(path.basename(file.path));
        final voice = int.tryParse(path.basename(file.parent.path));
        if (match == null || voice == null) continue;
        final key = (voice: voice, surah: int.parse(match[1]!));
        final length = (await file.stat()).size;
        if (length > 0) sizes[key] = (sizes[key] ?? 0) + length;
      }
    }
    return (
      free: disk.first,
      total: disk.last,
      sizes: Map<AudioKey, int>.unmodifiable(sizes),
    );
  });

  Future<Voice> _voice(int id) async {
    final value = await sync.store.read(_key(id));
    if (value != null) {
      final row = checked(() => jsonDecode(value) as Json);
      return (
        id: id,
        name: requiredText(row['name']),
        style: row['style'] as String?,
      );
    }
    // Individual files from versions before whole-surah downloads.
    final cache = await sync.store.read(
      'online:${sync.api.client.options.baseUrl}recitations',
    );
    if (cache != null) {
      try {
        final voices = checked(() => decodeVoices(envelope(jsonDecode(cache))));
        final match = voices.where((v) => v.id == id).firstOrNull;
        if (match != null) {
          await _remember(match);
          return match;
        }
      } on Failure catch (error) {
        // Stale catalog data must not prevent deletion of legacy downloads.
        if (error != Failure.invalid && error != Failure.unavailable) rethrow;
      }
    }
    return (id: id, name: '', style: null);
  }

  Future<void> _remember(Voice voice) => sync.store.write(
    _key(voice.id),
    jsonEncode({'name': voice.name, 'style': voice.style}),
  );

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FileSystemException {
      throw Failure.storage;
    } on MissingPluginException {
      throw Failure.unavailable;
    } on PlatformException {
      throw Failure.storage;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) throw Failure.cancelled;
      if (e.error is FileSystemException) throw Failure.storage;
      if (e.response?.statusCode == 429) throw Failure.busy;
      if (e.response?.statusCode == 404) throw Failure.unavailable;
      if (e.response != null) throw Failure.server;
      throw Failure.offline;
    }
  }

  @override
  Future<Map<AudioKey, AudioCopy>> inventory() => _guard(() async {
    final root = await _root();
    final result = <AudioKey, AudioCopy>{};
    if (!await root.exists()) return result;
    await for (final dir in root.list(followLinks: false)) {
      if (dir is! Directory) continue;
      final id = int.tryParse(path.basename(dir.path));
      if (id == null || id <= 0) continue;
      final files = <int, Set<String>>{};
      await for (final file in dir.list(followLinks: false)) {
        if (file is! File) continue;
        final match = _name.firstMatch(path.basename(file.path));
        if (match == null) continue;
        final number = int.parse(match[1]!);
        (files[number] ??= <String>{}).add(file.path);
      }
      if (files.isEmpty) continue;
      final voice = await _voice(id);
      for (final entry in files.entries) {
        final rows = await sync.rows(_resource(id), 'audio_file', entry.key);
        final found = <int>{};
        for (final row in rows) {
          final ref = reference(row['verse_key']);
          final track = decodeRecording(row, ref, voice);
          if (ref.surah == entry.key &&
              entry.value.contains(RecordingFiles.inFolder(dir, track).path)) {
            found.add(ref.ayah);
          }
        }
        result[(voice: id, surah: entry.key)] = (
          voice: voice,
          count: found.length,
        );
      }
    }
    return result;
  });

  @override
  Future<void> download(
    Voice voice,
    Chapter chapter,
    void Function(int) progress,
  ) => _guard(() async {
    if (_token != null) throw Failure.busy;
    final token = _token = CancelToken();
    try {
      final resource = _resource(voice.id);
      var rows = await sync.rows(resource, 'audio_file', chapter.number);
      if (rows.isEmpty) {
        await sync.ensure(resource);
        if (token.isCancelled) throw Failure.cancelled;
        rows = await sync.rows(resource, 'audio_file', chapter.number);
      }
      if (rows.length != chapter.count) throw Failure.unavailable;
      final tracks = <int, Recording>{};
      for (final row in rows) {
        final ref = reference(row['verse_key']);
        if (ref.surah != chapter.number ||
            ref.ayah < 1 ||
            ref.ayah > chapter.count ||
            tracks.containsKey(ref.ayah)) {
          throw Failure.invalid;
        }
        tracks[ref.ayah] = decodeRecording(row, ref, voice);
      }
      final folder = Directory(
        path.join((await _root()).path, voice.id.toString()),
      );
      await folder.create(recursive: true);
      if (voice.name.isNotEmpty) await _remember(voice);
      for (var i = 1; i <= chapter.count; i++) {
        if (token.isCancelled) throw Failure.cancelled;
        final track = tracks[i]!;
        final file = RecordingFiles.inFolder(folder, track);
        if (!await file.exists() || !await _valid(file)) {
          await _fetch(track, file, token);
        }
        progress(i);
      }
    } finally {
      _token = null;
    }
  });

  Future<bool> _valid(File file) async {
    if (await file.length() < 4) return false;
    final bytes = await file.openRead(0, 3).first;
    return String.fromCharCodes(bytes) == 'ID3' ||
        bytes[0] == 255 && bytes[1] & 224 == 224;
  }

  Future<void> _fetch(Recording track, File file, CancelToken token) async {
    final part = File('${file.path}.part');
    try {
      final response = await _http.downloadUri(
        track.url,
        part.path,
        cancelToken: token,
      );
      final length = int.tryParse(
        response.headers.value('content-length') ?? '',
      );
      if (response.statusCode != 200 ||
          length != null && length != await part.length() ||
          !await _valid(part)) {
        throw Failure.audio;
      }
      if (token.isCancelled) throw Failure.cancelled;
      await part.rename(file.path);
    } finally {
      if (await part.exists()) await part.delete();
    }
  }

  @override
  Future<void> remove(int voice, {int? surah}) => _guard(() async {
    if (_token != null) throw Failure.busy;
    final dir = Directory(
      path.join((await _root()).path, identifier(voice).toString()),
    );
    if (!await dir.exists()) return;
    await for (final file in dir.list(followLinks: false)) {
      if (file is! File) continue;
      final match = _name.firstMatch(
        path.basename(file.path).replaceFirst(RegExp(r'\.part$'), ''),
      );
      if (match != null && (surah == null || int.parse(match[1]!) == surah)) {
        await file.delete();
      }
    }
  });

  @override
  void cancel() => _token?.cancel();
  @override
  void close() {
    cancel();
    _http.close(force: true);
  }
}

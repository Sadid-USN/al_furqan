import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../domain/reader/reader.dart';
import '../../../core/reader/foundation.dart';
import 'contract.dart';

abstract final class RecordingFiles {
  static Future<Directory> rootDirectory() async {
    if (FoundationApi.base(FoundationApi.endpoint).isEmpty) {
      throw Failure.configuration;
    }
    final root = await getApplicationSupportDirectory();
    final origin = Uri.parse(FoundationApi.endpoint);
    return Directory(
      path.join(
        root.path,
        'foundation',
        Uri.encodeComponent(origin.authority),
        origin.pathSegments[1],
      ),
    );
  }

  static Future<Directory> _folder(int id) async =>
      Directory(path.join((await rootDirectory()).path, id.toString()));

  static Future<File> file(Recording track) async =>
      inFolder(await _folder(track.voice.id), track);

  static File inFolder(Directory dir, Recording track) {
    return File(
      path.join(
        dir.path,
        '${track.id}-${track.ref.surah}-${track.ref.ayah}-${Uri.encodeComponent(track.url.toString())}.mp3',
      ),
    );
  }

  static Future<void> reconcile(
    int voice,
    Future<Json?> Function(String id) lookup,
  ) async {
    try {
      final folder = await _folder(voice);
      if (!await folder.exists()) return;
      await for (final file in folder.list(followLinks: false)) {
        if (file is! File || !file.path.endsWith('.mp3')) continue;
        final id = path.basename(file.path).split('-').first;
        final row = await lookup(id);
        if (row != null) {
          try {
            final recording = decodeRecording(
              row,
              reference(row['verse_key']),
              (id: voice, name: '', style: null),
            );
            if ((await RecordingFiles.file(recording)).path == file.path) {
              continue;
            }
          } on Failure {
            // An invalid or withdrawn CDN location must not stay playable.
          }
        }
        await file.delete();
      }
    } on FileSystemException {
      throw Failure.storage;
    } on PlatformException {
      throw Failure.storage;
    }
  }
}

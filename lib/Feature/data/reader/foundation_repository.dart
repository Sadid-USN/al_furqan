import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import '../../../core/reader/foundation.dart';
import '../../domain/reader/reader.dart';
import 'contract.dart';
import 'sync.dart';
import 'storage.dart';

Future<T> _parse<T>(String raw, T Function(Json) parse) =>
    Isolate.run(() => checked(() => parse(envelope(jsonDecode(raw)))));

class FoundationRepository implements ReaderRepository, ReaderUpdates {
  final _revisions = StreamController<void>.broadcast();
  @override
  Stream<void> get revisions => _revisions.stream;
  FoundationRepository(
    this.api,
    this.store, {
    this.sync,
    Stream<Object>? reconnect,
  }) {
    _network = reconnect?.listen(
      (_) => refresh(),
      onError: (Object _) => refresh(),
    );
  }
  StreamSubscription<Object>? _network;
  final FoundationApi api;
  final ReaderStore store;
  final ContentSync? sync;
  String get _base => api.client.options.baseUrl;
  Timer? _retry;
  bool _closed = false;
  Future<void>? _refresh;
  Future<void> refresh() =>
      _refresh ??= _update().whenComplete(() => _refresh = null);
  Future<void> _update() async {
    final s = sync;
    if (s == null || _closed || _base.isEmpty) return;
    final revision = s.revision;
    _retry?.cancel();
    var wait = const Duration(hours: 6);
    try {
      for (final resource in {core, layout, ...await s.tracked()}) {
        if (_closed) return;
        try {
          await s.ensure(resource);
        } on Failure catch (e) {
          if (e == Failure.offline) rethrow;
          wait = const Duration(minutes: 30);
        }
      }
    } on Failure catch (e) {
      wait = e == Failure.offline
          ? const Duration(minutes: 1)
          : const Duration(minutes: 30);
    } finally {
      if (!_closed && s.revision != revision) _revisions.add(null);
      if (!_closed) _retry = Timer(wait, refresh);
    }
  }

  @override
  Future<Position> restore() async {
    final p = await store.restore();
    unawaited(refresh());
    if (await store.read('qf:origin') != _base) {
      return p.copyWith(voice: null, edition: null);
    }
    return p;
  }

  @override
  Future<void> save(Position p) async {
    await store.save(p);
    await store.write('qf:origin', _base);
  }

  Future<T> _load<T>(String path, T Function(Json) parse) async {
    final key = 'online:$_base$path';
    final cached = await store.read(key);
    if (cached != null) {
      try {
        return await _parse(cached, parse);
      } on Failure catch (e) {
        if (e != Failure.invalid && e != Failure.unavailable) rethrow;
      }
    }
    final raw = await api.get(path);
    final value = await _parse(raw, parse);
    await store.write(key, raw);
    return value;
  }

  @override
  Future<Leaf> page(int number) async {
    if (!Mushaf.valid(number)) throw Failure.invalid;
    return await sync?.page(number) ??
        await _load('pages/$number', (json) => decodePage(json, number));
  }

  @override
  Future<List<Chapter>> chapters() async =>
      await sync?.chapters() ?? await _load('chapters', decodeChapters);
  @override
  Future<List<Edition>> editions(bool tafsir) => _load(
    tafsir ? 'tafsirs' : 'translations',
    (json) => decodeEditions(json, tafsir),
  );
  @override
  Future<List<Voice>> voices(Verse ref) => _load('recitations', decodeVoices);

  Future<List<Json>> _resource(
    Resource resource,
    String type,
    int chapter,
  ) async {
    final s = sync ?? (throw Failure.configuration);
    final existing = await s.rows(resource, type, chapter);
    if (existing.isNotEmpty) return existing;
    await s.ensure(resource);
    return s.rows(resource, type, chapter);
  }

  @override
  Future<Map<Verse, String>> notes(int chapter, Edition edition) async {
    final r = (
      group: edition.tafsir ? 'tafsirs' : 'translations',
      id: identifier(int.tryParse(edition.id)),
    );
    final info = (await chapters())[chapter - 1];
    final rows = await _resource(
      r,
      edition.tafsir ? 'tafsir' : 'translation',
      chapter,
    );
    return decodeNotes(
      {'group': r.group, 'id': r.id, 'rows': rows},
      info,
      edition,
    );
  }

  @override
  Future<Recording> recording(Verse ref, Voice voice) async {
    final rows = await _resource(
      (group: 'recitations', id: identifier(voice.id)),
      'audio_file',
      ref.surah,
    );
    final row = rows.where((row) => row['verse_key'] == ref.key).singleOrNull;
    if (row == null) throw Failure.unavailable;
    final count = await sync!.wordCount(ref);
    return decodeRecording({...row, 'word_count': count}, ref, voice);
  }

  @override
  void cancelPagesExcept(int number) => api.cancelPagesExcept(number);
  @override
  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    await _network?.cancel();
    api.close();
    await _refresh;
    await _revisions.close();
    await store.close();
  }
}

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

class FoundationRepository
    implements ReaderRepository, VoiceNames, ReaderUpdates, ReaderPreparation {
  @override
  Stream<Preparation?> get preparation =>
      sync?.progress
          .where((event) => event.resource == core || event.resource == _layout)
          .map((event) => event.value) ??
      const Stream.empty();

  final _revisions = StreamController<void>.broadcast();
  @override
  Stream<void> get revisions => _revisions.stream;
  FoundationRepository(
    this.api,
    this.store, {
    this.sync,
    Stream<Object>? reconnect,
  }) : _layout = sync == null
           ? layout // The page-only API serves Uthmani Hafs.
           : (group: layout.group, id: Mushaf.defaultId) {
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
  Resource _layout;
  @override
  Future<List<VerseHit>> verseCatalog() async {
    final source = sync ?? (throw Failure.unavailable);
    return source.verseCatalog(_layout);
  }

  String get _layoutKey => 'qf:mushaf:$_base';
  @override
  int get selectedMushaf => _layout.id;

  @override
  Future<void> selectMushaf(int id, int page) async {
    if (!Mushaf.supported.contains(id) || !Mushaf.valid(page)) {
      throw Failure.invalid;
    }
    final s = sync ?? (throw Failure.configuration);
    final target = (group: layout.group, id: id);
    for (final r in [core, target]) {
      if (!await s.available(r)) await s.ensure(r);
    }
    final loaded = await s.page(page, edition: target);
    if (loaded == null) throw Failure.unavailable;
    final current = await s.page(page, edition: _layout);
    if (current != null &&
        (current.refs.first != loaded.refs.first ||
            current.refs.last != loaded.refs.last)) {
      throw Failure.invalid;
    }
    await store.write(_layoutKey, id.toString());
    _layout = target;
    if (!_closed) _revisions.add(null);
  }

  @override
  Future<int> cacheBytes({bool clear = false}) async {
    final s = sync ?? (throw Failure.configuration);
    if (clear) {
      await downloadedEditions(false);
      await downloadedEditions(true);
    }
    return s.store.cacheBytes(clear: clear);
  }

  String _metadata(Resource r) => 'qf:edition:${sync!.scope(r)}';
  Future<void> _remember(Edition e, Resource r) async {
    final key = _metadata(r);
    final value = jsonEncode({'name': e.name, 'language': e.language});
    if (await store.read(key) != value) await store.write(key, value);
  }

  @override
  Future<List<Edition>> downloadedEditions(bool tafsir) async {
    final s = sync;
    if (s == null) return [];
    final group = tafsir ? 'tafsirs' : 'translations';
    final result = <Edition>[];
    for (final r in await s.tracked()) {
      if (r.group != group || !await s.available(r)) continue;
      final raw = await store.read(_metadata(r));
      if (raw != null) {
        result.add(
          checked(() {
            final m = jsonDecode(raw) as Json;
            return (
              id: r.id.toString(),
              name: requiredText(m['name']),
              language: requiredText(m['language']),
              tafsir: tafsir,
            );
          }),
        );
      } else {
        // Older installations only held display metadata in the catalog.
        final cached = await store.read('online:$_base$group');
        if (cached == null) continue;
        final list = await _parse(
          cached,
          (json) => decodeEditions(json, tafsir),
        );
        final e = list.where((e) => e.id == r.id.toString()).firstOrNull;
        if (e != null) {
          await _remember(e, r);
          result.add(e);
        }
      }
    }
    return result;
  }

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
      for (final resource in {core, _layout, ...await s.tracked()}) {
        if (_closed) return;
        try {
          await s.ensure(resource);
        } on Failure catch (e) {
          if (e.isConnectionError) rethrow;
          wait = const Duration(minutes: 30);
        }
      }
    } on Failure catch (e) {
      wait = e.isConnectionError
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
    final id = int.tryParse(await store.read(_layoutKey) ?? '');
    if (id != null && Mushaf.supported.contains(id)) {
      _layout = (group: layout.group, id: id);
    }
    unawaited(refresh());
    if (await store.read('qf:origin') != _base) {
      return p.copyWith(voice: null, edition: null);
    }
    final active = p.edition;
    final savedId = int.tryParse(active?.id ?? '');
    if (active != null && savedId != null && sync != null) {
      final r = (
        group: active.tafsir ? 'tafsirs' : 'translations',
        id: savedId,
      );
      if (await sync!.available(r) && await store.read(_metadata(r)) == null) {
        await _remember(active, r);
      }
    }
    return p;
  }

  @override
  Future<void> save(Position p) async {
    await store.save(p);
    await store.write('qf:origin', _base);
  }

  @override
  Future<int> checkServer() async {
    // Explicit diagnostics must exercise HTTPS even when local data is fresh.
    final chapters = await _parse(await api.get('chapters'), decodeChapters);
    return chapters.length;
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
  Future<ListeningVerse> listeningVerse(String locale) {
    final language = switch (locale) {
      'en' => 'english',
      'ru' => 'russian',
      _ => throw Failure.unavailable,
    };
    return _load('reminder/$locale', (data) {
      if (data['key'] != '7:204' || data['language'] != language) {
        throw Failure.invalid;
      }
      identifier(data['id']);
      return (
        arabic: requiredText(data['arabic']),
        translation: requiredText(data['translation']),
        edition: requiredText(data['edition']),
      );
    });
  }

  @override
  Future<Leaf> page(int number) async {
    if (!Mushaf.valid(number)) throw Failure.invalid;
    final active = _layout;
    final leaf = await sync?.page(number, edition: active);
    if (leaf != null) return leaf;
    if (active != layout) {
      // A fresh install can request its first page while bootstrap is running.
      // Share the same sync operations with refresh and adjacent pages.
      final s = sync ?? (throw Failure.configuration);
      for (final r in [core, active]) {
        if (!await s.available(r)) await s.ensure(r);
      }
      return await s.page(number, edition: active) ??
          (throw Failure.unavailable);
    }
    return _load('pages/$number', (json) => decodePage(json, number));
  }

  @override
  Future<List<Chapter>> chapters() async =>
      await sync?.chapters(edition: _layout) ??
      await _load('chapters', decodeChapters);
  @override
  Future<List<Edition>> editions(bool tafsir) async {
    final group = tafsir ? 'tafsirs' : 'translations';
    final list = await _load(group, (json) => decodeEditions(json, tafsir));
    final s = sync;
    if (s != null) {
      for (final r in await s.tracked()) {
        if (r.group != group || !await s.available(r)) continue;
        final e = list.where((e) => e.id == r.id.toString()).firstOrNull;
        if (e != null) await _remember(e, r);
      }
    }
    return list;
  }

  @override
  Future<Map<int, String>> voiceNames(String language) =>
      _load('recitations/$language', decodeVoiceNames);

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
  Future<String?> downloadedNote(
    Chapter chapter,
    Verse ref,
    Edition edition,
  ) async {
    if (chapter.number != ref.surah) throw Failure.invalid;
    final local = sync;
    if (local == null) return null;
    final r = _editionResource(edition);
    final rows = await local.rows(
      r,
      edition.tafsir ? 'tafsir' : 'translation',
      ref.surah,
    );
    return (await _decodeEdition(r, chapter, edition, rows, only: ref))[ref];
  }

  // A grouped commentary can begin in a previous surah. Resolve its parent
  // within the same snapshot without adding the parent's verse to this page.
  Future<Map<Verse, String>> _decodeEdition(
    Resource r,
    Chapter chapter,
    Edition edition,
    List<Json> rows, {
    Verse? only,
  }) async {
    final selected = only == null
        ? rows
        : rows.where((row) => row['verse_key'] == only.key).toList();
    if (only != null && selected.isEmpty) return {};
    final parents = <Json>[];
    if (edition.tafsir) {
      final chapters = <int>{};
      for (final row in selected) {
        if (row['text'] == null || row['text'] == '') {
          chapters.add(reference(row['group_verse_key_from']).surah);
        }
      }
      for (final number in chapters) {
        if (number == chapter.number) {
          if (only != null) parents.addAll(rows);
        } else {
          parents.addAll(await sync!.rows(r, 'tafsir', number));
        }
      }
    }
    return decodeNotes(
      {'group': r.group, 'id': r.id, 'rows': selected},
      chapter,
      edition,
      parents: parents,
    );
  }

  Resource _editionResource(Edition edition) => (
    group: edition.tafsir ? 'tafsirs' : 'translations',
    id: identifier(int.tryParse(edition.id)),
  );

  @override
  Future<Map<Verse, String>> notes(int chapter, Edition edition) async {
    final r = _editionResource(edition);
    final info = (await chapters())[chapter - 1];
    final rows = await _resource(
      r,
      edition.tafsir ? 'tafsir' : 'translation',
      chapter,
    );
    final notes = await _decodeEdition(r, info, edition, rows);
    await _remember(edition, r);
    return notes;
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
    await sync?.closeProgress();
    await _revisions.close();
    await store.close();
  }
}

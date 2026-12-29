import 'dart:async';

import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:al_furqan/Feature/presentation/reader/verse_search_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_furqan/Feature/presentation/reader/verse_history_bloc.dart';

class _Catalog extends Fake implements ReaderRepository {
  final pending = Completer<List<VerseHit>>();
  int requests = 0;
  @override
  Future<List<VerseHit>> verseCatalog() async {
    if (++requests == 1) throw Failure.storage;
    return pending.future;
  }
}

class _History implements VerseHistoryStore {
  final ready = Completer<List<String>>();
  final writes = <List<String>>[];
  bool writable = true;
  @override
  Future<List<String>> recentQueries() => ready.future;
  @override
  Future<void> saveQueries(List<String> queries) async {
    if (!writable) throw Failure.storage;
    writes.add(queries);
  }
}

void main() {
  test(
    'slow restore and rapid history edits preserve order, limit and deletion',
    () async {
      final store = _History();
      final history = VerseHistoryBloc(store);
      addTearDown(history.close);
      final cleared = history.stream.firstWhere((s) => s.items.isEmpty);
      for (var i = 0; i <= VerseHistoryBloc.limit; i++) {
        history.add(RememberQuery('item $i'));
      }
      history
        ..add(RememberQuery(' item 3 '))
        ..add(ForgetQuery('item 4'))
        ..add(ForgetQuery('item 5'))
        ..add(ClearVerseHistory());
      store.ready.complete(['old']);
      await cleared;
      expect(
        store.writes.every((items) => items.length <= VerseHistoryBloc.limit),
        isTrue,
      );
      final beforeClear = store.writes[store.writes.length - 2];
      expect(beforeClear.first, 'item 3');
      expect(beforeClear.toSet().length, VerseHistoryBloc.limit - 2);
      expect(beforeClear, isNot(contains('item 4')));
      expect(beforeClear, isNot(contains('item 5')));
      expect(store.writes.last, isEmpty);
    },
  );
  test('failed deletion keeps the saved queries visible', () async {
    final store = _History()..writable = false;
    store.ready.complete(['sample']);
    final history = VerseHistoryBloc(store);
    addTearDown(history.close);
    history.add(ClearVerseHistory());
    final state = await history.stream.firstWhere((s) => s.failure != null);
    expect(state.failure, Failure.storage);
    expect(state.items, ['sample']);
  });

  test(
    'retry keeps the latest verse query and does not override the active tab',
    () async {
      final source = _Catalog();
      final bloc = VerseSearchBloc(source);
      addTearDown(bloc.close);
      bloc.add(ChooseSearch(true));
      await bloc.stream.firstWhere((state) => state.verses);
      expect(source.requests, 0);
      bloc.add(FindVerse('old'));
      await bloc.stream.firstWhere((state) => state.error == Failure.storage);
      bloc
        ..add(ChooseSearch(true))
        ..add(FindVerse('old'))
        ..add(FindVerse('new'))
        ..add(ChooseSearch(false));
      await bloc.stream.firstWhere(
        (state) => !state.verses && state.query == 'new',
      );
      source.pending.complete([
        VerseHit((surah: 1, ayah: 1), 1, 'old'),
        VerseHit((surah: 1, ayah: 2), 1, 'new'),
      ]);
      final loaded = await bloc.stream.firstWhere(
        (state) => state.results != null,
      );
      expect(loaded.verses, isFalse);
      expect(loaded.results!.single.text, 'new');
      bloc.add(ChooseSearch(true));
      final shown = await bloc.stream.firstWhere((state) => state.verses);
      expect(shown.results!.single.text, 'new');
      expect(source.requests, 2);
    },
  );
}

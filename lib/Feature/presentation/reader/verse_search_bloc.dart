import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/reader.dart';

sealed class VerseSearchEvent {}

final class ChooseSearch extends VerseSearchEvent {
  ChooseSearch(this.verses);
  final bool verses;
}

final class FindVerse extends VerseSearchEvent {
  FindVerse(this.text);
  final String text;
}

final class VerseSearchState {
  const VerseSearchState({
    this.verses = false,
    this.query = '',
    this.results,
    this.error,
  });
  final bool verses;
  final String query;
  final List<VerseHit>? results;
  final Failure? error;
}

class VerseSearchBloc extends Bloc<VerseSearchEvent, VerseSearchState> {
  VerseSearchBloc(ReaderRepository repo) : super(const VerseSearchState()) {
    on<VerseSearchEvent>((event, emit) async {
      switch (event) {
        case ChooseSearch(:final verses):
          emit(
            VerseSearchState(
              verses: verses,
              query: state.query,
              results: state.results,
            ),
          );
        case FindVerse(:final text):
          emit(_search(text));
      }
      if (!state.verses ||
          VerseHit.awaitingQuery(state.query) ||
          _catalog != null ||
          _loading) {
        return;
      }
      _loading = true;
      try {
        _catalog = await repo.verseCatalog();
        if (!emit.isDone) emit(_search(state.query));
      } on Failure catch (error) {
        if (!emit.isDone) {
          emit(
            VerseSearchState(
              verses: state.verses,
              query: state.query,
              error: error,
            ),
          );
        }
      } finally {
        _loading = false;
      }
    });
  }

  bool _loading = false;
  List<VerseHit>? _catalog;

  VerseSearchState _search(String query) => VerseSearchState(
    verses: state.verses,
    query: query,
    results: _catalog == null
        ? null
        : List.unmodifiable(VerseHit.find(_catalog!, query)),
  );
}

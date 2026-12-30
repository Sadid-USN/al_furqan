import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/reader.dart';

sealed class VerseHistoryEvent {}

final class LoadVerseHistory extends VerseHistoryEvent {}

final class RememberQuery extends VerseHistoryEvent {
  RememberQuery(this.query);
  final String query;
}

final class ForgetQuery extends VerseHistoryEvent {
  ForgetQuery(this.query);
  final String query;
}

final class ClearVerseHistory extends VerseHistoryEvent {}

class VerseHistoryState {
  const VerseHistoryState(this.items, [this.failure]);
  final List<String> items;
  final Failure? failure;
}

class VerseHistoryBloc extends Bloc<VerseHistoryEvent, VerseHistoryState> {
  VerseHistoryBloc(this._store) : super(const VerseHistoryState([])) {
    // One queue keeps a slow restore or write from undoing a later deletion.
    on<VerseHistoryEvent>(
      _handle,
      transformer: (events, handle) => events.asyncExpand(handle),
    );
    add(LoadVerseHistory());
  }

  final VerseHistoryStore? _store;
  static const limit = 10;

  Future<void> _handle(
    VerseHistoryEvent event,
    Emitter<VerseHistoryState> emit,
  ) async {
    final items = state.items;
    try {
      final List<String> next;
      switch (event) {
        case LoadVerseHistory():
          next = await _store?.recentQueries() ?? const [];
        case RememberQuery(:final query):
          final value = query.trim();
          if (VerseHit.awaitingQuery(value) || items.firstOrNull == value) {
            return;
          }
          next = [value, ...items.where((item) => item != value)];
        case ForgetQuery(:final query):
          next = items.where((item) => item != query).toList();
        case ClearVerseHistory():
          next = const [];
      }
      final updated = List<String>.unmodifiable(next.take(limit));
      if (event is! LoadVerseHistory) await _store?.saveQueries(updated);
      emit(VerseHistoryState(updated));
    } on Failure catch (error) {
      emit(VerseHistoryState(items, error));
    }
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/reader.dart';

typedef VerseNoteData = ({Edition edition, String text});
typedef VerseNotes = ({List<VerseNoteData> items, Failure? error});

final class ReadVerseNotes {
  const ReadVerseNotes(this.chapter, this.ref, this.preferred);
  final Chapter chapter;
  final Verse ref;
  final Edition? preferred;
}

// Each instance belongs to one selection. Never trigger a catalog refresh here.
class VerseNotesBloc extends Bloc<ReadVerseNotes, VerseNotes?> {
  VerseNotesBloc(ReaderRepository repository) : super(null) {
    on<ReadVerseNotes>((event, emit) async {
      final items = <VerseNoteData>[];
      Failure? error;
      for (final tafsir in [false, true]) {
        try {
          final books = await repository.downloadedEditions(tafsir);
          for (final book in books) {
            if (emit.isDone) return;
            try {
              final text = await repository.downloadedNote(
                event.chapter,
                event.ref,
                book,
              );
              if (text == null || text.trim().isEmpty) continue;
              final preferred = event.preferred;
              final first =
                  preferred?.tafsir == book.tafsir && preferred?.id == book.id;
              items.insert(first ? 0 : items.length, (
                edition: book,
                text: text,
              ));
            } on Failure catch (failure) {
              error ??= failure;
            }
          }
        } on Failure catch (failure) {
          error ??= failure;
        }
        if (emit.isDone) return;
      }
      emit((items: List<VerseNoteData>.unmodifiable(items), error: error));
    });
  }
}

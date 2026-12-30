import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/reader.dart';

typedef VerseNoteData = ({Edition edition, String text});
typedef VerseNotes = ({List<VerseNoteData> items, Failure? error, bool busy});

sealed class VerseNotesEvent {
  const VerseNotesEvent();
}

final class DownloadVerseNote extends VerseNotesEvent {
  const DownloadVerseNote(this.ref, this.edition);
  final Verse ref;
  final Edition edition;
}

final class ReadVerseNotes extends VerseNotesEvent {
  const ReadVerseNotes(this.chapter, this.ref, this.preferred);
  final Chapter? chapter;
  final Verse ref;
  final Edition? preferred;
}

// Each instance belongs to one selection. Never trigger a catalog refresh here.
class VerseNotesBloc extends Bloc<VerseNotesEvent, VerseNotes?> {
  VerseNotesBloc(ReaderRepository repository) : super(null) {
    on<ReadVerseNotes>((event, emit) async {
      final items = <VerseNoteData>[];
      Failure? error;
      final chapter = event.chapter;
      if (chapter != null) {
        try {
          final books = await repository.downloadedEditions(true);
          for (final book in books) {
            if (emit.isDone) return;
            try {
              final text = await repository.downloadedNote(
                chapter,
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
      emit((
        items: List<VerseNoteData>.unmodifiable(items),
        error: error,
        busy: false,
      ));
    });
    on<DownloadVerseNote>((event, emit) async {
      final previous = state;
      if (previous == null || previous.busy) return;
      final items = previous.items;
      emit((items: items, error: null, busy: true));
      try {
        final notes = await repository.notes(event.ref.surah, event.edition);
        if (emit.isDone) return;
        final text = notes[event.ref];
        if (text == null || text.trim().isEmpty) throw Failure.unavailable;
        emit((
          items: List<VerseNoteData>.unmodifiable([
            (edition: event.edition, text: text),
            ...items,
          ]),
          error: null,
          busy: false,
        ));
      } on Failure catch (failure) {
        if (!emit.isDone) emit((items: items, error: failure, busy: false));
      }
    });
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';

sealed class CatalogEvent {}

class LoadCatalog extends CatalogEvent {}

class MeasureStorage extends CatalogEvent {}

class RecitersState {
  const RecitersState({
    this.voices = const [],
    this.chapters = const [],
    this.space,
    this.failure,
    this.loading = false,
  });
  final List<Voice> voices;
  final List<Chapter> chapters;
  final AudioSpace? space;
  final Failure? failure;
  final bool loading;
}

class RecitersBloc extends Bloc<CatalogEvent, RecitersState> {
  RecitersBloc(ReaderRepository repo, AudioLibrary? library)
    : super(const RecitersState(loading: true)) {
    on<CatalogEvent>((event, emit) async {
      if (event is LoadCatalog) {
        emit(RecitersState(loading: true, space: state.space));
        try {
          final chapters = await repo.chapters();
          if (chapters.isEmpty) throw Failure.unavailable;
          emit(
            RecitersState(
              chapters: chapters,
              loading: true,
              space: state.space,
            ),
          );
          final voices = await repo.voices((
            surah: chapters.first.number,
            ayah: 1,
          ));
          emit(
            RecitersState(
              voices: voices,
              chapters: chapters,
              space: state.space,
            ),
          );
        } on Failure catch (e) {
          emit(
            RecitersState(
              chapters: state.chapters,
              space: state.space,
              failure: e,
            ),
          );
        }
      } else if (library is AudioStorage) {
        AudioSpace? space;
        try {
          space = await (library as AudioStorage).space();
        } on Failure {
          // Keep offline recordings accessible even if capacity cannot be read.
          space = null;
        }
        if (!emit.isDone) {
          emit(
            RecitersState(
              voices: state.voices,
              chapters: state.chapters,
              space: space,
              failure: state.failure,
              loading: state.loading,
            ),
          );
        }
      }
    });
    add(LoadCatalog());
    add(MeasureStorage());
  }
}

enum AudioFilter { queued, saved, missing }

sealed class FilterEvent {}

class SearchAudio extends FilterEvent {
  SearchAudio(this.text);
  final String text;
}

class SelectFilter<T> extends FilterEvent {
  SelectFilter(this.value);
  final T? value;
}

typedef FilterState<T> = ({String query, T? filter});

class FilterBloc<T> extends Bloc<FilterEvent, FilterState<T>> {
  FilterBloc() : super((query: '', filter: null)) {
    on<SearchAudio>(
      (event, emit) =>
          emit((query: event.text.trim().toLowerCase(), filter: state.filter)),
    );
    on<SelectFilter<T>>(
      (event, emit) => emit((query: state.query, filter: event.value)),
    );
  }
}

class AllowMobile {
  const AllowMobile(this.enabled);
  final bool enabled;
}

class DownloadOptionsBloc extends Bloc<AllowMobile, bool> {
  DownloadOptionsBloc() : super(false) {
    on<AllowMobile>((event, emit) => emit(event.enabled));
  }
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/reader/design.dart';
import '../../domain/reader/reader.dart';

part 'reader_bloc.freezed.dart';

sealed class ReaderEvent {
  const ReaderEvent();
}

final class OpenReader extends ReaderEvent {}

final class Turn extends ReaderEvent {
  const Turn(this.number);
  final int number;
}

final class ToggleParallel extends ReaderEvent {
  const ToggleParallel([this.translation]);
  final Edition? translation;
}

final class RevealVerse extends ReaderEvent {
  const RevealVerse(this.page, this.ref);
  final int page;
  final Verse ref;
}

final class _ClearFocus extends ReaderEvent {}

final class Flip extends ReaderEvent {}

final class FlipDone extends ReaderEvent {}

final class Touch extends ReaderEvent {}

final class Pin extends ReaderEvent {
  const Pin(this.value);
  final bool value;
}

final class Expire extends ReaderEvent {}

final class Mark extends ReaderEvent {}

final class SetTajweed extends ReaderEvent {
  const SetTajweed(this.enabled);
  final bool enabled;
}

final class SetBluetoothResume extends ReaderEvent {
  const SetBluetoothResume(this.enabled);
  final bool enabled;
}

final class ToggleTheme extends ReaderEvent {}

final class Informed extends ReaderEvent {}

final class Retry extends ReaderEvent {}

final class SelectEdition extends ReaderEvent {
  const SelectEdition(this.value);
  final Edition value;
}

final class SelectVoice extends ReaderEvent {
  const SelectVoice(this.value);
  final Voice value;
}

final class Lookup extends ReaderEvent {
  const Lookup(this.query);
  final String query;
}

enum Menu { chapters, translation, tafsir, voice }

final class Browse extends ReaderEvent {
  const Browse(this.menu);
  final Menu menu;
}

final class _Loaded extends ReaderEvent {
  const _Loaded(this.n, this.mushaf, this.leaf, this.error);
  final int mushaf;
  final int n;
  final Leaf? leaf;
  final Failure? error;
}

final class _Notes extends ReaderEvent {
  const _Notes(this.version, this.items, this.error, [this.arabic = const {}]);
  final Map<Verse, List<Word>> arabic;
  final int version;
  final List<Entry>? items;
  final Failure? error;
}

final class _Preparing extends ReaderEvent {
  const _Preparing(this.progress);
  final Preparation? progress;
}

final class _Revision extends ReaderEvent {}

final class _StorageError extends ReaderEvent {}

@freezed
abstract class ReaderState with _$ReaderState {
  const ReaderState._();
  const factory ReaderState({
    @Default(Position()) Position position,
    Preparation? preparation,
    ({int page, Verse ref})? focus,
    @Default(false) bool ready,
    @Default(false) bool panels,
    Edition? parallelEdition,
    @Default({}) Map<Verse, List<Word>> arabic,
    @Default(false) bool flipping,
    @Default(false) bool pinned,
    @Default(false) bool storageError,
    @Default({}) Map<int, Leaf> pages,
    @Default({}) Map<int, Failure> errors,
    @Default([]) List<Chapter> chapters,
    @Default([]) List<Edition> editions,
    @Default([]) List<Edition> downloaded,
    @Default([]) List<Voice> voices,
    @Default('') String query,
    Menu? menu,
    @Default(false) bool browsing,
    Failure? menuError,
    List<Entry>? entries,
    Failure? reverseError,
  }) = _ReaderState;
  bool get parallel => parallelEdition != null;
  Leaf? get current => pages[position.page];
  List<Chapter> get filtered => chapters
      .where(
        (s) =>
            s.number.toString() == query ||
            s.name.contains(query) ||
            s.english.toLowerCase().contains(query) ||
            s.transliteration.toLowerCase().contains(query) ||
            s.meaning.toLowerCase().contains(query),
      )
      .toList();
}

class QuranReaderBloc extends Bloc<ReaderEvent, ReaderState> {
  QuranReaderBloc(this.read, {this.timeout = R.autoHide})
    : super(const ReaderState()) {
    final source = read.repository;
    if (source is ReaderUpdates) {
      _changes = (source as ReaderUpdates).revisions.listen((_) {
        if (!isClosed) add(_Revision());
      });
    }
    if (source is ReaderPreparation) {
      _progress = (source as ReaderPreparation).preparation.listen((value) {
        if (!isClosed) add(_Preparing(value));
      });
    }
    on<OpenReader>(_open);
    on<Browse>(_browse);
    on<ReaderEvent>(
      _handle,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }
  final ReadPage read;
  final Duration timeout;
  ReaderRepository get repo => read.repository;
  StreamSubscription<Preparation?>? _progress;
  StreamSubscription<void>? _changes;
  Timer? _timer, _focusTimer;
  int _version = 0, _menuVersion = 0;
  final _loading = <int>{};
  bool _accessibility = false;
  Future<void> _writes = Future.value();
  void accessible(bool value) {
    _accessibility = value;
    _reset();
  }

  void _reset() {
    _timer?.cancel();
    if (state.panels && !state.pinned && !_accessibility) {
      _timer = Timer(timeout, () => add(Expire()));
    }
  }

  Future<void> _open(OpenReader event, Emitter<ReaderState> emit) async {
    Position position;
    try {
      position = await repo.restore();
    } on Failure {
      emit(state.copyWith(storageError: true));
      position = const Position();
    }
    if (emit.isDone) return;
    emit(state.copyWith(ready: true, position: position));
    _window();
    add(const Browse(Menu.chapters));
  }

  Future<void> _browse(Browse event, Emitter<ReaderState> emit) async {
    final id = ++_menuVersion;
    emit(
      state.copyWith(
        menu: event.menu,
        browsing: true,
        menuError: null,
        query: '',
      ),
    );
    var local = const <Edition>[];
    try {
      final kind = event.menu;
      if (kind == Menu.translation || kind == Menu.tafsir) {
        local = await repo.downloadedEditions(kind == Menu.tafsir);
        if (emit.isDone || id != _menuVersion) return;
        if (local.isNotEmpty) {
          emit(
            state.copyWith(browsing: false, downloaded: local, editions: local),
          );
        }
      }
      final chapters = kind == Menu.chapters ? await repo.chapters() : null;
      final voices = kind == Menu.voice
          ? await repo.voices(
              state.current?.refs.first ?? (throw Failure.unavailable),
            )
          : null;
      final editions = kind == Menu.translation || kind == Menu.tafsir
          ? await repo.editions(kind == Menu.tafsir)
          : null;
      if (emit.isDone || id != _menuVersion) return;
      if (editions != null) {
        // Catalog lookup may have restored metadata for older downloads.
        local = await repo.downloadedEditions(kind == Menu.tafsir);
        if (emit.isDone || id != _menuVersion) return;
      }
      emit(
        state.copyWith(
          browsing: false,
          chapters: chapters ?? state.chapters,
          voices: voices ?? state.voices,
          downloaded: local,
          editions: editions == null
              ? state.editions
              : [
                  ...local,
                  ...editions.where(
                    (e) => !local.any((saved) => saved.id == e.id),
                  ),
                ],
        ),
      );
    } on Failure catch (e) {
      if (!emit.isDone && id == _menuVersion) {
        emit(state.copyWith(browsing: false, menuError: e, downloaded: local));
      }
    }
  }

  void _window() {
    final n = state.position.page;
    repo.cancelPagesExcept(n);
    for (final i in [n, n - 1, n + 1]) {
      if (Mushaf.valid(i) && !state.pages.containsKey(i) && _loading.add(i)) {
        unawaited(_fetch(i));
      }
    }
  }

  Future<void> _fetch(int n) async {
    final mushaf = repo.selectedMushaf;
    try {
      final leaf = await repo.page(n);
      if (!isClosed) add(_Loaded(n, mushaf, leaf, null));
    } on Failure catch (e) {
      if (!isClosed) add(_Loaded(n, mushaf, null, e));
    }
  }

  Future<void> _reverse() async {
    final id = ++_version;
    final p = state.position;
    final leaf = state.current;
    final parallel = state.parallel;
    if ((!p.back && !parallel) ||
        p.edition == null ||
        leaf == null ||
        state.entries != null) {
      return;
    }
    try {
      final result = await read.reverse(leaf, p.edition!);
      final arabic = <Verse, List<Word>>{};
      if (parallel && !p.edition!.tafsir) {
        for (final entry in result) {
          if (isClosed || id != _version) return;
          arabic[entry.ref] = await read.completeWords(leaf, entry.ref);
        }
      }
      if (!isClosed) add(_Notes(id, result, null, arabic));
    } on Failure catch (e) {
      if (!isClosed) add(_Notes(id, null, e));
    }
  }

  void _scheduleFocusClear(int page) {
    _focusTimer?.cancel();
    if (state.pages.containsKey(page)) {
      _focusTimer = Timer(R.autoHide, () => add(_ClearFocus()));
    }
  }

  void _handle(ReaderEvent event, Emitter<ReaderState> emit) {
    if (!state.ready) return;
    final p = state.position;
    var next = p;
    var reload = false;
    switch (event) {
      case OpenReader() || Browse():
        return;
      case RevealVerse(:final page, :final ref):
        next = p.copyWith(back: false);
        emit(
          state.copyWith(
            focus: (page: page, ref: ref),
            panels: false,
            parallelEdition: null,
          ),
        );
        _scheduleFocusClear(page);
      case _ClearFocus():
        emit(state.copyWith(focus: null));
        return;
      case Turn(:final number):
        if (!Mushaf.valid(number) || number == p.page || state.flipping) return;
        next = p.copyWith(page: number);
        emit(
          state.copyWith(
            focus: state.focus?.page == number ? state.focus : null,
            pages: Map.of(state.pages)
              ..removeWhere((k, _) => (number - k).abs() > 1),
            errors: const {},
            entries: null,
            reverseError: null,
          ),
        );
        reload = true;
      case ToggleParallel(:final translation):
        if (state.flipping ||
            state.current == null ||
            translation?.tafsir == true) {
          return;
        }
        next = p.copyWith(back: false, edition: translation ?? p.edition);
        emit(
          state.copyWith(
            parallelEdition: translation,
            panels: false,
            entries: null,
            arabic: const {},
            reverseError: null,
          ),
        );
        reload = true;
      case Flip():
        if (state.flipping || state.current == null) return;
        final edition = p.back ? state.parallelEdition ?? p.edition : p.edition;
        next = p.copyWith(back: !p.back, edition: edition);
        emit(
          state.copyWith(
            flipping: true,
            entries: edition == p.edition ? state.entries : null,
            panels: false,
            reverseError: null,
          ),
        );
        reload = true;
      case FlipDone():
        emit(state.copyWith(flipping: false));
      case Touch():
        if (!state.flipping) emit(state.copyWith(panels: !state.panels));
      case Pin(:final value):
        emit(state.copyWith(pinned: value));
      case Expire():
        if (!state.pinned && !_accessibility) {
          emit(state.copyWith(panels: false));
        }
      case Informed():
        next = p.copyWith(informed: true);
      case Mark():
        final marks = Set.of(p.marks);
        if (!marks.add(p.page)) marks.remove(p.page);
        next = p.copyWith(marks: marks);
      case SetTajweed(:final enabled):
        next = p.copyWith(tajweed: enabled);
      case SetBluetoothResume(:final enabled):
        next = p.copyWith(bluetoothResume: enabled);
      case ToggleTheme():
        next = p.copyWith(dark: !p.dark);
      case Lookup(:final query):
        emit(state.copyWith(query: query.trim().toLowerCase()));
        return;
      case SelectVoice(:final value):
        next = p.copyWith(voice: value);
      case SelectEdition(:final value):
        if (state.parallel && !p.back && value.tafsir) return;
        next = p.copyWith(edition: value);
        emit(
          state.copyWith(
            parallelEdition: state.parallel && !value.tafsir
                ? value
                : state.parallelEdition,
            entries: null,
            reverseError: null,
          ),
        );
        reload = true;
      case _Preparing(:final progress):
        if (state.current == null || progress == null) {
          emit(state.copyWith(preparation: progress));
        }
        return;
      case _Revision():
        // Keep the current leaf visible until the refreshed page is validated.
        _version++;
        emit(state.copyWith(entries: null, reverseError: null));
        if (!state.browsing && !state.pinned) add(const Browse(Menu.chapters));
        for (final n in [p.page, p.page - 1, p.page + 1]) {
          if (Mushaf.valid(n) && _loading.add(n)) unawaited(_fetch(n));
        }
        return;
      case Retry():
        if (state.chapters.isEmpty) add(const Browse(Menu.chapters));
        emit(state.copyWith(errors: const {}, reverseError: null));
        reload = true;
      case _Loaded(:final n, :final mushaf, :final leaf, :final error):
        _loading.remove(n);
        if ((n - p.page).abs() > 1) return;
        if (mushaf != repo.selectedMushaf) {
          if (_loading.add(n)) unawaited(_fetch(n));
          return;
        }
        if (error == Failure.cancelled) {
          _window();
          return;
        }
        emit(
          state.copyWith(
            pages: {...state.pages, n: ?leaf},
            errors: error == null
                ? ({...state.errors}..remove(n))
                : {...state.errors, n: error},
          ),
        );
        if (state.focus?.page == n) _scheduleFocusClear(n);
        if (n == p.page && state.current != null) unawaited(_reverse());
        return;
      case _Notes(:final version, :final items, :final error):
        if (version == _version) {
          emit(
            state.copyWith(
              entries: items,
              arabic: event.arabic,
              reverseError: error,
            ),
          );
        }
        return;
      case _StorageError():
        emit(state.copyWith(storageError: true));
        return;
    }
    if (next != p) {
      emit(state.copyWith(position: next));
      _writes = _writes.then((_) => repo.save(next)).onError<Failure>((_, _) {
        if (!isClosed) add(_StorageError());
      });
    }
    if (reload) {
      _window();
      unawaited(_reverse());
    }
    _reset();
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _focusTimer?.cancel();
    await _progress?.cancel();
    await _changes?.cancel();
    await super.close();
    await _writes;
  }
}

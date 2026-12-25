import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/reader/reader.dart';

sealed class SettingsEvent {}

final class ReadStorage extends SettingsEvent {}

final class ClearTemporaryCache extends SettingsEvent {}

final class SwitchMushaf extends SettingsEvent {
  SwitchMushaf(this.id, this.page);
  final int id, page;
}

class SettingsState {
  const SettingsState(
    this.mushaf, {
    this.bytes,
    this.busy,
    this.failure,
    this.cleared = false,
  });
  final int mushaf;
  final int? bytes;
  final SettingsEvent? busy;
  final Failure? failure;
  final bool cleared;
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc(this.repo) : super(SettingsState(repo.selectedMushaf)) {
    on<SettingsEvent>(_handle);
  }
  final ReaderRepository repo;
  Future<void> _handle(SettingsEvent event, Emitter<SettingsState> emit) async {
    if (state.busy != null) return;
    emit(SettingsState(repo.selectedMushaf, bytes: state.bytes, busy: event));
    try {
      if (event is SwitchMushaf) await repo.selectMushaf(event.id, event.page);
      final clear = event is ClearTemporaryCache;
      final bytes = await repo.cacheBytes(clear: clear);
      if (!emit.isDone) {
        emit(SettingsState(repo.selectedMushaf, bytes: bytes, cleared: clear));
      }
    } on Failure catch (error) {
      if (!emit.isDone) {
        emit(
          SettingsState(
            repo.selectedMushaf,
            bytes: state.bytes,
            failure: error,
          ),
        );
      }
    }
  }
}

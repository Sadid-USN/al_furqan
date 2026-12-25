import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ListeningEvent {}

final class VerseInterrupted extends ListeningEvent {}

final class ListeningReset extends ListeningEvent {}

class ListeningGuard extends Bloc<ListeningEvent, int> {
  static const threshold = 3;
  static const limit = Duration(minutes: 1);
  Timer? _timer;
  ListeningGuard() : super(0) {
    on<VerseInterrupted>((event, emit) {
      if (locked) return;
      emit(state + 1);
      if (locked) _timer = Timer(limit, () => add(ListeningReset()));
    });
    on<ListeningReset>((event, emit) {
      _timer?.cancel();
      emit(0);
    });
  }
  bool get warned => state >= threshold;
  bool get locked => state > threshold;
  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}

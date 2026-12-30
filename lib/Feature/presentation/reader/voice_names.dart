import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';

final class VoiceLanguage {
  const VoiceLanguage(this.code);
  final String code;
}

typedef NamesState = ({String code, Map<int, String> labels, Failure? failure});

class VoiceNamesBloc extends Bloc<VoiceLanguage, NamesState> {
  VoiceNamesBloc(ReaderRepository repository)
    : super((code: 'en', labels: const {}, failure: null)) {
    on<VoiceLanguage>((event, emit) async {
      final code = event.code;
      final request = ++_generation;
      emit((code: code, labels: const {}, failure: null));
      if (code == 'en' || repository is! VoiceNames) return;
      try {
        final labels = await (repository as VoiceNames).voiceNames(code);
        if (request == _generation) {
          emit((code: code, labels: Map.unmodifiable(labels), failure: null));
        }
      } on Failure catch (failure) {
        if (request == _generation) {
          emit((code: code, labels: const {}, failure: failure));
        }
      }
    });
  }
  int _generation = 0;
}

extension VoiceLabel on BuildContext {
  String voiceLabel(Voice voice) {
    final names = watch<VoiceNamesBloc?>()?.state;
    final label = names?.code == locale.languageCode
        ? names?.labels[voice.id]
        : null;
    return label ??
        (voice.name.isEmpty
            ? '${LocaleKeys.voice.tr(context: this)} ${voice.id}'
            : voice.name);
  }
}

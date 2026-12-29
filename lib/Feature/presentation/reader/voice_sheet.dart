import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'reciter_tile.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'voice_names.dart';
import 'reader_bloc.dart';
import 'reader_search_sheet.dart';

class VoiceSheet extends StatelessWidget {
  const VoiceSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<QuranReaderBloc>().state;
    final terms = state.query.split(RegExp(r'\s+'));
    final rows = <Widget>[];
    for (final voice in state.voices) {
      final style = voice.style;
      final label = voiceStyle(style);
      final keywords = [
        voice.name,
        context.voiceLabel(voice),
        ?style,
        ?label,
      ].join(' ').toLowerCase();
      if (!terms.every(keywords.contains)) continue;
      rows.add(
        VoiceRow(
          key: ValueKey(voice.id),
          voice: voice,
          style: label,
          selected: voice.id == state.position.voice?.id,
        ),
      );
    }
    return ReaderSearchSheet(
      menu: Menu.voice,
      title: LocaleKeys.reciters,
      hint: LocaleKeys.voiceSearch,
      icon: Icons.headphones,
      count: rows.length,
      rows: rows,
    );
  }
}

class VoiceRow extends StatelessWidget {
  const VoiceRow({
    super.key,
    required this.voice,
    required this.style,
    required this.selected,
  });
  final Voice voice;
  final String? style;
  final bool selected;

  @override
  Widget build(BuildContext context) => ReciterTile(
    voice: voice,
    selected: selected,
    detail: style,
    onTap: () => Navigator.pop(context, voice),
  );
}

String? voiceStyle(String? style) => switch (style?.toLowerCase()) {
  'murattal' => LocaleKeys.murattal.tr(),
  'mujawwad' => LocaleKeys.mujawwad.tr(),
  'muallim' => LocaleKeys.muallim.tr(),
  _ => style,
};

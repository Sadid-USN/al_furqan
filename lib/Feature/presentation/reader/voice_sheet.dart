import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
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
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return ReaderSearchRow(
      active: selected,
      verticalPadding: R.m,
      onTap: () => Navigator.pop(context, voice),
      badge: Icon(
        selected ? Icons.graphic_eq : Icons.mic_none_outlined,
        size: R.icon,
        color: selected ? colors.onPrimary : colors.primary,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.voiceLabel(voice),
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? colors.primary : colors.onSurface,
                  ),
                ),
                if (style case final label?)
                  Text(
                    label,
                    style: text.bodyMedium?.copyWith(color: colors.primary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: R.s),
          Icon(
            selected ? Icons.check_circle : Icons.play_circle_outline,
            color: colors.primary,
            semanticLabel: (selected ? LocaleKeys.selected : LocaleKeys.play)
                .tr(context: context),
          ),
        ],
      ),
    );
  }
}

String? voiceStyle(String? style) => switch (style?.toLowerCase()) {
  'murattal' => LocaleKeys.murattal.tr(),
  'mujawwad' => LocaleKeys.mujawwad.tr(),
  'muallim' => LocaleKeys.muallim.tr(),
  _ => style,
};

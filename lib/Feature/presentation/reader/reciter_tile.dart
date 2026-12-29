import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import '../../../core/reader/haptics.dart';
import '../../domain/reader/reader.dart';
import 'voice_names.dart';
import 'wood_surface.dart';

class ReciterTile extends StatelessWidget {
  const ReciterTile({
    super.key,
    required this.voice,
    required this.selected,
    required this.detail,
    required this.onTap,
    this.sample,
  });
  final Voice voice;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;
  final Widget? sample;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = context.voiceLabel(voice);
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? c.librarySelection : c.woodSheet,
        shape: RoundedRectangleBorder(
          side: selected ? BorderSide(color: c.brass) : BorderSide.none,
          borderRadius: BorderRadius.circular(R.l),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: hapticTap(onTap),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: R.s),
            child: Row(
              children: [
                ReciterAvatar(
                  name: name,
                  identity: voice.name,
                  selected: selected,
                ),
                const SizedBox(width: R.m),
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: R.medallion + R.xl,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: selected ? c.librarySelection : c.woodOutline,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: R.m),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontFamily: R.librarySerif,
                                        fontFamilyFallback: R.libraryFallback,
                                        fontWeight: FontWeight.w600,
                                        color: c.woodInk,
                                      ),
                                ),
                                if (detail case final label?)
                                  Text(
                                    label,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: c.woodSecondary),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (sample case final button?) ...[
                          button,
                          Icon(
                            Icons.chevron_right_rounded,
                            color: c.woodKey,
                            size: R.icon,
                          ),
                        ] else
                          const WoodPlayDisc(icon: Icons.play_arrow_rounded),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReciterAvatar extends StatelessWidget {
  const ReciterAvatar({
    super.key,
    required this.name,
    required this.identity,
    required this.selected,
  });
  final String name, identity;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    String initial(String word) => word
        .replaceFirst(
          RegExp(r'^(?:al|as|ar|ash|аль|ар|ас|аш)[-‑]', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^[‘’ʻ\x27\x60ʿ]+'), '')
        .characters
        .take(1)
        .toString()
        .toUpperCase();
    final letters = [
      if (words.isNotEmpty) initial(words.first),
      if (words.length > 1) initial(words.last),
    ].join();
    final leather = c.leather(identity.hashCode);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: R.medallion,
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(R.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    c.woodShade,
                    c.foil,
                    c.brass,
                    c.woodShade,
                    c.foil,
                    c.woodEdge,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    blurRadius: R.xs,
                    offset: const Offset(0, R.woodRing),
                    color: c.woodShade.withAlpha(120),
                  ),
                ],
              ),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.all(R.s),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.foil),
                  gradient: RadialGradient(
                    colors: [
                      Color.lerp(leather, c.foil, .09)!,
                      leather,
                      Color.lerp(leather, c.woodShade, .55)!,
                    ],
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    letters,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontFamily: R.librarySerif,
                      fontFamilyFallback: R.libraryFallback,
                      color: c.foil,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            if (selected)
              Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.woodLight,
                    border: Border.all(color: c.brass),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: R.body,
                    color: c.woodShade,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

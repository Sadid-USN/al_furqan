import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';

class WoodSurface extends StatelessWidget {
  const WoodSurface({
    super.key,
    required this.child,
    this.radius = R.radius,
    this.accent = false,
  });
  final Widget child;
  final double radius;
  final bool accent;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _WoodGrain(context.colors, radius, accent),
          ),
        ),
      ),
      Material(type: MaterialType.transparency, child: child),
    ],
  );
}

class _WoodGrain extends CustomPainter {
  const _WoodGrain(this.colors, this.radius, this.accent);
  final double radius;
  final bool accent;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final wash = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: accent
          ? [
              Color.lerp(colors.woodKey, colors.woodLight, .13)!,
              colors.woodKey,
              Color.lerp(colors.woodKey, colors.woodShade, .23)!,
            ]
          : [colors.woodTop, colors.woodBase],
    );
    canvas.drawRect(rect, Paint()..shader = wash.createShader(rect));
    // Fixed seed keeps the grain stationary across rebuilds and resizing.
    final random = math.Random(17);
    final stroke = Paint()..style = PaintingStyle.stroke;
    for (double y = 0; y < size.height; y += .6 + random.nextDouble()) {
      stroke
        ..strokeWidth = .35 + random.nextDouble()
        ..color = (random.nextBool() ? colors.woodLight : colors.woodShade)
            .withAlpha(6 + random.nextInt(18));
      final bend = math.sin(y / R.m) * R.xs;
      final line = Path()..moveTo(0, y);
      line.cubicTo(
        size.width * .32,
        y + bend,
        size.width * .68,
        y - bend + random.nextDouble(),
        size.width,
        y + bend / 2,
      );
      canvas.drawPath(line, stroke);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(R.rule), Radius.circular(radius)),
      stroke
        ..strokeWidth = R.rule
        ..color = colors.woodLight.withAlpha(85),
    );
  }

  @override
  bool shouldRepaint(_WoodGrain oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.radius != radius ||
      oldDelegate.accent != accent;
}

/// Raised wood face shared by the selector, playback buttons and filters.
class WoodControl extends StatelessWidget {
  const WoodControl({
    super.key,
    required this.child,
    this.accent = false,
    this.card = false,
  });
  final Widget child;
  final bool accent, card;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final edge = BorderSide(color: accent ? c.brass : c.woodEdge);
    return Material(
      elevation: R.woodRing,
      shadowColor: c.woodShade,
      clipBehavior: Clip.antiAlias,
      shape: card
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(R.l),
              side: edge,
            )
          : StadiumBorder(side: edge),
      child: WoodSurface(
        accent: accent,
        radius: card ? R.l : R.touch,
        child: child,
      ),
    );
  }
}

class WoodAction extends StatelessWidget {
  const WoodAction({
    super.key,
    required this.icon,
    this.accent = true,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final bool accent;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Opacity(
      opacity: onPressed == null ? 0.55 : 1,
      child: WoodControl(
        accent: accent,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(R.touch),
            foregroundColor: accent ? c.woodOnKey : c.woodInk,
            disabledForegroundColor: accent ? c.woodOnKey : c.woodInk,
            textStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontFamily: R.librarySerif,
              fontFamilyFallback: R.libraryFallback,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: hapticTap(onPressed),
          icon: Icon(icon),
          label: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class WoodOption extends StatelessWidget {
  const WoodOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
  });
  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = selected ? c.woodOnKey : c.woodInk;
    return WoodControl(
      card: true,
      accent: selected,
      child: ListTile(
        enabled: onTap != null,
        selected: selected,
        textColor: ink,
        iconColor: ink,
        selectedColor: ink,
        leading: icon == null ? null : Icon(icon),
        title: Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: ink,
            fontFamily: R.librarySerif,
            fontFamilyFallback: R.libraryFallback,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, style: TextStyle(color: ink)),
        trailing: Icon(
          selected
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
        ),
        onTap: hapticTap(onTap),
      ),
    );
  }
}

class WoodChoice extends StatelessWidget {
  const WoodChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      child: WoodControl(
        accent: selected,
        child: TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(R.playSize, R.touch),
            foregroundColor: selected ? c.woodOnKey : c.woodInk,
            padding: const EdgeInsets.symmetric(horizontal: R.l),
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontFamily: R.librarySerif,
              fontFamilyFallback: R.libraryFallback,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: hapticTap(onTap),
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class WoodPlayDisc extends StatelessWidget {
  const WoodPlayDisc({super.key, required this.icon, this.large = false});
  final IconData icon;
  final bool large;
  @override
  Widget build(BuildContext context) => WoodControl(
    accent: true,
    child: SizedBox.square(
      dimension: large ? R.audioButton : R.xxl,
      child: Icon(
        icon,
        color: context.colors.woodOnKey,
        size: large ? R.audioIcon : R.icon,
      ),
    ),
  );
}

/// Scoped to menus and settings so the Mushaf retains its own colors.
class WoodTheme extends StatelessWidget {
  const WoodTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final c = base.colorScheme;
    final colors = c.copyWith(
      primary: c.woodKey,
      onPrimary: c.woodOnKey,
      surface: c.woodCard,
      onSurface: c.woodInk,
      onSurfaceVariant: c.woodSecondary,
      outline: c.woodOutline,
      secondary: c.woodKey,
      secondaryContainer: c.woodTop,
      onSecondaryContainer: c.woodInk,
      surfaceContainerHighest: c.woodSheet,
      surfaceTint: c.woodCard,
    );
    return Theme(
      data: base.copyWith(
        colorScheme: colors,
        scaffoldBackgroundColor: c.woodSheet,
        dividerColor: colors.outline,
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: colors.primary,
          linearTrackColor: colors.primary.withAlpha(32),
        ),
        listTileTheme: ListTileThemeData(
          iconColor: colors.primary,
          textColor: colors.onSurface,
          selectedColor: colors.primary,
          selectedTileColor: colors.primary.withAlpha(20),
        ),
        chipTheme: base.chipTheme.copyWith(
          shape: const StadiumBorder(),
          side: BorderSide(color: colors.outline),
        ),
        dialogTheme: base.dialogTheme.copyWith(backgroundColor: c.woodSheet),
        switchTheme: SwitchThemeData(
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.primary
                : colors.outline.withAlpha(100),
          ),
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.onPrimary
                : colors.surface,
          ),
        ),
        textTheme: base.textTheme.apply(
          bodyColor: colors.onSurface,
          displayColor: colors.onSurface,
        ),
        iconTheme: base.iconTheme.copyWith(color: colors.onSurface),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: colors.primary,
          selectionColor: colors.primary.withAlpha(55),
          selectionHandleColor: colors.primary,
        ),
        extensions: [
          ...base.extensions.values.where((e) => e is! Paper),
          context.paper.copyWith(
            page: c.woodSheet,
            edge: Color.alphaBlend(c.woodEdge.withAlpha(24), c.woodSheet),
            label: c.woodSecondary,
            gold: c.woodKey,
            ink: c.woodInk,
          ),
        ],
      ),
      child: child,
    );
  }
}

class WoodLoader extends HookWidget {
  const WoodLoader({super.key, this.icon = Icons.menu_book_rounded});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final turn = useAnimationController(duration: R.woodTurn);
    useEffect(() {
      if (reduced) {
        turn.stop();
      } else {
        turn.repeat();
      }
      return null;
    }, [reduced, turn]);
    return Semantics(
      label: LocaleKeys.loading.tr(context: context),
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: R.audioButton,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.woodKey),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(R.xs),
                    child: RotationTransition(
                      turns: turn,
                      child: ExcludeSemantics(
                        child: CircularProgressIndicator(
                          value: .72,
                          strokeCap: StrokeCap.round,
                          strokeWidth: R.woodRing,
                          color: c.woodOnKey,
                          backgroundColor: c.woodOnKey.withAlpha(48),
                        ),
                      ),
                    ),
                  ),
                ),
                Icon(icon, color: c.woodOnKey, size: R.icon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WoodAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WoodAppBar({super.key, required this.title, this.actions});
  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppBar(
      leading: ModalRoute.of(context)?.impliesAppBarDismissal == true
          ? BackButton(onPressed: hapticTap(() => Navigator.maybePop(context)))
          : null,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      titleTextStyle: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w600, color: c.woodInk),
      actions: actions,
      centerTitle: true,
      backgroundColor: c.woodTop,
      foregroundColor: c.woodInk,
      scrolledUnderElevation: 0,
      flexibleSpace: const WoodSurface(radius: 0, child: SizedBox.expand()),
    );
  }
}

class WoodCard extends StatelessWidget {
  const WoodCard({super.key, required this.child, this.selected = false});
  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(R.l),
        side: BorderSide(color: selected ? c.primary : c.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class WoodSwitchTile extends StatelessWidget {
  const WoodSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });
  final Widget title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      title: title,
      onTap: hapticTap(() => onChanged(!value)),
      trailing: Switch.adaptive(
        activeTrackColor: context.colors.primary,
        value: value,
        onChanged: hapticSwitch(onChanged),
      ),
    ),
  );
}

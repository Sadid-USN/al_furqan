part of 'controls.dart';

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    final colors = context.colors;
    return Listener(
      onPointerDown: (_) => bloc.add(const Pin(true)),
      onPointerUp: (_) => bloc.add(const Pin(false)),
      onPointerCancel: (_) => bloc.add(const Pin(false)),
      child: Material(
        elevation: R.xs,
        shadowColor: colors.woodShade.withAlpha(78),
        color: colors.woodBase,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.radius),
          side: BorderSide(color: colors.woodEdge),
        ),
        child: WoodSurface(
          child: Padding(padding: const EdgeInsets.all(R.xs), child: child),
        ),
      ),
    );
  }
}

class _WoodInset extends StatelessWidget {
  const _WoodInset({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Ink(
      decoration: ShapeDecoration(
        color: colors.woodLight.withAlpha(
          colors.brightness == Brightness.dark ? 20 : 72,
        ),
        shape: StadiumBorder(
          side: BorderSide(color: colors.woodShade.withAlpha(100)),
        ),
        shadows: [
          BoxShadow(
            color: colors.woodLight.withAlpha(
              colors.brightness == Brightness.dark ? 8 : 70,
            ),
            offset: const Offset(0, R.rule),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _WoodDivider extends StatelessWidget {
  const _WoodDivider();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: R.xl,
    child: VerticalDivider(
      width: R.rule,
      color: context.colors.woodInk.withAlpha(65),
    ),
  );
}

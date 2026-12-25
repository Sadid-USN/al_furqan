import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import 'paper.dart';
import 'reader_bloc.dart';

class ReaderSearchSheet extends HookWidget {
  const ReaderSearchSheet({
    super.key,
    required this.menu,
    required this.icon,
    required this.title,
    required this.hint,
    required this.count,
    required this.rows,
    this.onSubmit,
  });
  final Menu menu;
  final IconData icon;
  final String title, hint;
  final int count;
  final List<Widget> rows;
  final VoidCallback? onSubmit;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    final state = context.watch<QuranReaderBloc>().state;
    final input = useTextEditingController();
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxHeight < R.compactSheet;
          return Column(
            children: [
              if (!compact) ...[
                const SizedBox(height: R.m),
                Container(
                  width: R.handle,
                  height: R.xs,
                  decoration: BoxDecoration(
                    color: colors.outline,
                    borderRadius: BorderRadius.circular(R.xs),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    R.l,
                    R.xs,
                    R.s,
                    R.s,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: colors.primary),
                      const SizedBox(width: R.m),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                title.tr(context: context),
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: R.s),
                            if (!state.browsing && state.menuError == null)
                              Text(
                                '$count',
                                style: text.titleMedium?.copyWith(
                                  color: colors.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: LocaleKeys.close.tr(context: context),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: R.l),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) => bloc.add(Lookup(value)),
                        onSubmitted: (_) {
                          if (count == 1 &&
                              !state.browsing &&
                              state.menuError == null) {
                            onSubmit?.call();
                          }
                        },
                        decoration: InputDecoration(
                          hintText: hint.tr(context: context),
                          filled: true,
                          isDense: true,
                          fillColor: colors.primary.withValues(alpha: .07),
                          prefixIcon: Icon(Icons.search, color: colors.primary),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(R.l),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: state.query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: LocaleKeys.clearSearch.tr(
                                    context: context,
                                  ),
                                  icon: const Icon(Icons.cancel_outlined),
                                  onPressed: () {
                                    input.clear();
                                    bloc.add(const Lookup(''));
                                  },
                                ),
                        ),
                      ),
                    ),
                    if (compact)
                      IconButton(
                        tooltip: LocaleKeys.close.tr(context: context),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: R.s),
              Expanded(
                child:
                    state.browsing ||
                        state.menu != menu ||
                        state.menuError != null
                    ? LoadStatus(
                        error: state.menuError,
                        retry: () {
                          input.clear();
                          bloc.add(Browse(menu));
                        },
                      )
                    : ListView(
                        key: ValueKey(state.query),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.symmetric(horizontal: R.m),
                        children: [
                          if (count == 0)
                            Padding(
                              padding: const EdgeInsets.all(R.xl),
                              child: Text(
                                (state.query.isEmpty
                                        ? LocaleKeys.empty
                                        : LocaleKeys.noMatches)
                                    .tr(context: context),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ...rows,
                          Padding(
                            padding: const EdgeInsets.all(R.l),
                            child: Text(
                              LocaleKeys.credit.tr(context: context),
                              textAlign: TextAlign.center,
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ReaderSearchRow extends StatelessWidget {
  const ReaderSearchRow({
    super.key,
    required this.active,
    required this.onTap,
    required this.badge,
    required this.child,
    this.verticalPadding = R.s,
  });
  final bool active;
  final VoidCallback onTap;
  final Widget badge, child;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: active,
      child: Material(
        color: active
            ? colors.primary.withValues(alpha: .09)
            : context.paper.page,
        borderRadius: BorderRadius.circular(R.l),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: R.s),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: R.handle,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: active
                                ? colors.primary
                                : colors.primary.withValues(alpha: .045),
                            shape: StarBorder(
                              points: 8,
                              innerRadiusRatio: .84,
                              pointRounding: .38,
                              valleyRounding: .35,
                              side: BorderSide(
                                color: colors.primary.withValues(
                                  alpha: active ? 1 : .28,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      badge,
                    ],
                  ),
                ),
                const SizedBox(width: R.m),
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: verticalPadding),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: colors.outline.withValues(
                            alpha: active ? 0 : .56,
                          ),
                        ),
                      ),
                    ),
                    child: child,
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

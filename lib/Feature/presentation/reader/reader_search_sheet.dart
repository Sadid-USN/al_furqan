import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import 'paper.dart';
import 'wood_search.dart';
import 'wood_surface.dart';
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
    final input = useTextEditingController(
      text: menu == Menu.chapters ? state.query : null,
    );
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxHeight < R.compactSheet;
          final submit =
              count == 1 && !state.browsing && state.menuError == null
              ? onSubmit
              : null;
          return Column(
            children: [
              if (menu == Menu.chapters)
                WoodSearchInput(
                  animatedCaret: true,
                  input: input,
                  hint: hint.tr(context: context),
                  onSubmit: submit,
                )
              else
                WoodSearch(
                  compact: compact,
                  title: title,
                  icon: icon,
                  hint: hint,
                  input: input,
                  count: state.browsing || state.menuError != null
                      ? null
                      : count,
                  onSubmit: submit,
                ),
              Expanded(
                child:
                    state.browsing ||
                        state.menu != menu ||
                        state.menuError != null
                    ? LoadStatus(
                        loader: const WoodLoader(),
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
                          const SizedBox(height: R.l),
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
          onTap: hapticTap(onTap),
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

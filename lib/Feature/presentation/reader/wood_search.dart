import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import 'reader_bloc.dart';
import 'search_caret.dart';
import 'wood_surface.dart';

class WoodSearch extends StatelessWidget {
  const WoodSearch({
    super.key,
    required this.title,
    required this.icon,
    required this.hint,
    required this.input,
    required this.compact,
    this.count,
    this.onSubmit,
  });
  final String title, hint;
  final IconData icon;
  final TextEditingController input;
  final bool compact;
  final int? count;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact)
          WoodSearchHeader(
            icon: icon,
            count: count,
            heading: Text(
              title.tr(context: context),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.woodInk,
              ),
            ),
          ),
        WoodSearchInput(
          input: input,
          hint: hint.tr(context: context),
          onSubmit: onSubmit,
          close: compact,
        ),
      ],
    );
  }
}

class _SearchClose extends StatelessWidget {
  const _SearchClose();
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: LocaleKeys.close.tr(context: context),
    color: context.colors.woodInk,
    onPressed: hapticTap(() => Navigator.pop(context)),
    icon: const Icon(Icons.close_rounded),
  );
}

class WoodSearchHeader extends StatelessWidget {
  const WoodSearchHeader({
    super.key,
    required this.heading,
    this.icon,
    this.count,
  });
  final Widget heading;
  final IconData? icon;
  final int? count;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return WoodSurface(
      radius: 0,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(R.l, R.s, R.s, R.xs),
        child: Column(
          children: [
            Container(
              width: R.handle,
              height: R.xs,
              decoration: BoxDecoration(
                color: colors.woodInk.withAlpha(85),
                borderRadius: BorderRadius.circular(R.xs),
              ),
            ),
            Row(
              children: [
                if (icon != null) Icon(icon, color: colors.woodInk),
                const SizedBox(width: R.m),
                Expanded(child: heading),
                if (icon == null)
                  SizedBox(
                    width: R.handle,
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : R.searchSwitch,
                      child: count == null
                          ? null
                          : FittedBox(
                              key: ValueKey(count),
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$count',
                                style: text.labelLarge?.copyWith(
                                  color: colors.woodInk,
                                ),
                              ),
                            ),
                    ),
                  )
                else if (count != null)
                  Text(
                    '$count',
                    style: text.labelLarge?.copyWith(color: colors.woodInk),
                  ),
                const _SearchClose(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WoodSearchInput extends StatelessWidget {
  const WoodSearchInput({
    super.key,
    required this.input,
    required this.hint,
    this.onSubmit,
    this.onChanged,
    this.close = false,
    this.animatedCaret = false,
  });
  final TextEditingController input;
  final String hint;
  final VoidCallback? onSubmit;
  final ValueChanged<String>? onChanged;
  final bool close;
  final bool animatedCaret;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(R.l, R.m, R.l, R.s),
      child: Row(
        children: [
          Expanded(
            child: WoodSearchField(
              controller: input,
              hint: hint,
              onChanged: onChanged ?? (q) => bloc.add(Lookup(q)),
              onSubmit: onSubmit,
              animatedCaret: animatedCaret,
            ),
          ),
          if (close) const _SearchClose(),
        ],
      ),
    );
  }
}

class WoodSearchField extends HookWidget {
  const WoodSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onSubmit,
    this.animatedCaret = false,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmit;
  final bool animatedCaret;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final empty = useListenableSelector(
      controller,
      () => controller.text.isEmpty,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(R.l),
      borderSide: BorderSide(color: colors.outline),
    );
    final focus = useFocusNode();
    final scroll = useScrollController();
    final animate = animatedCaret && !MediaQuery.disableAnimationsOf(context);
    return SearchCaret(
      enabled: animate,
      focus: focus,
      scroll: scroll,
      controller: controller,
      child: TextField(
        showCursor: animate ? false : null,
        focusNode: focus,
        scrollController: scroll,
        controller: controller,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        onSubmitted: (_) => onSubmit?.call(),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: text.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: animatedCaret ? FontWeight.w300 : null,
          ),
          filled: true,
          fillColor: colors.surface,
          isDense: true,
          prefixIcon: Icon(Icons.search_rounded, color: colors.primary),
          enabledBorder: border,
          border: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: colors.primary, width: R.woodRing),
          ),
          suffixIcon: empty
              ? null
              : IconButton(
                  tooltip: LocaleKeys.clearSearch.tr(context: context),
                  icon: const Icon(Icons.cancel_outlined),
                  color: colors.primary,
                  onPressed: hapticTap(() {
                    controller.clear();
                    onChanged('');
                  }),
                ),
        ),
      ),
    );
  }
}

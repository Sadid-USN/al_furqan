import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/haptics.dart';
import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'paper.dart';
import 'library_shelf.dart';
import 'wood_search.dart';
import 'wood_surface.dart';
import 'reader_bloc.dart';

class EditionSheet extends HookWidget {
  const EditionSheet({super.key, required this.type});
  final Menu type;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    final s = context.watch<QuranReaderBloc>().state;
    final input = useTextEditingController();
    final preferred = AppLocales.languageKey(context.locale)
        .tr(context: context);
    final groups = <String, List<Edition>>{};
    final query = s.query.split(RegExp(r'\s+'));
    final untranslated = <String>{};
    for (final edition in s.editions) {
      if (s.downloaded.contains(edition)) continue;
      final label = context.language(edition.language);
      if (label == edition.language) untranslated.add(label);
      final terms = '$label ${edition.language} ${edition.name}'.toLowerCase();
      if (query.every(terms.contains)) {
        (groups[label] ??= []).add(edition);
      }
    }
    final current = s.position.edition;
    final selected = current != null && current.tafsir == (type == Menu.tafsir)
        ? context.language(current.language)
        : null;
    int rank(String label) => label == selected
        ? 0
        : label == preferred
        ? 1
        : untranslated.contains(label)
        ? 3
        : 2;
    final languages = groups.keys.toList()
      ..sort((a, b) {
        final order = rank(a).compareTo(rank(b));
        return order == 0 ? a.compareTo(b) : order;
      });

    final local = s.downloaded.where((e) {
      final terms = '${context.language(e.language)} ${e.language} ${e.name}'
          .toLowerCase();
      return query.every(terms.contains);
    });
    final shelves = <String, List<Edition>>{
      if (local.isNotEmpty)
        LocaleKeys.onDevice.tr(context: context): local.toList(),
      for (final language in languages)
        language: groups[language]!..sort((a, b) => a.name.compareTo(b.name)),
    };
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxHeight < R.compactSheet ||
            MediaQuery.viewInsetsOf(context).bottom > 0;
        return FractionallySizedBox(
          heightFactor: compact ? 1 : R.searchSheetHeight,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                WoodSurface(
                  radius: 0,
                  child: Column(
                    children: [
                      if (!compact) ...[
                        const SizedBox(height: R.s),
                        Container(
                          width: R.handle,
                          height: R.xs,
                          decoration: BoxDecoration(
                            color: context.colors.woodInk.withAlpha(110),
                            borderRadius: BorderRadius.circular(R.xs),
                          ),
                        ),
                        Row(
                          children: [
                            const SizedBox(width: R.touch),
                            Expanded(
                              child: Text(
                                (type == Menu.translation
                                        ? LocaleKeys.translation
                                        : LocaleKeys.tafsir)
                                    .tr(context: context),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontFamily: R.librarySerif,
                                      fontFamilyFallback: R.libraryFallback,
                                      fontWeight: FontWeight.bold,
                                      color: context.colors.woodInk,
                                    ),
                              ),
                            ),
                            IconButton(
                              tooltip: LocaleKeys.close.tr(context: context),
                              onPressed: hapticTap(
                                () => Navigator.pop(context),
                              ),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ],
                      WoodSearchInput(
                        input: input,
                        close: compact,
                        hint: LocaleKeys.editionSearch.tr(context: context),
                      ),
                    ],
                  ),
                ),
                if (s.menuError != null && s.downloaded.isNotEmpty)
                  TextButton.icon(
                    onPressed: hapticTap(() => bloc.add(Browse(type))),
                    icon: const Icon(Icons.refresh),
                    label: Text(LocaleKeys.localEditions.tr(context: context)),
                  ),
                Expanded(
                  child:
                      s.browsing ||
                          s.menu != type ||
                          (s.menuError != null && s.downloaded.isEmpty)
                      ? LoadStatus(
                          loader: const WoodLoader(),
                          error: s.menuError,
                          retry: () {
                            input.clear();
                            bloc.add(Browse(type));
                          },
                        )
                      : shelves.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: R.xxl,
                                  color: context.paper.label,
                                ),
                                const SizedBox(height: R.s),
                                Text(
                                  (s.query.isEmpty
                                          ? LocaleKeys.empty
                                          : LocaleKeys.noMatches)
                                      .tr(context: context),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                if (s.query.isNotEmpty)
                                  Text(
                                    LocaleKeys.trySearch.tr(context: context),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: context.paper.label,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        )
                      : LibraryShelf(
                          key: ValueKey(s.query),
                          groups: shelves,
                          current: current,
                          downloaded: s.downloaded.toSet(),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/reader/design.dart';
import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';
import 'paper.dart';
import 'reader_bloc.dart';

class EditionSheet extends HookWidget {
  const EditionSheet({super.key, required this.type});
  final Menu type;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuranReaderBloc>();
    final s = context.watch<QuranReaderBloc>().state;
    final input = useTextEditingController();
    final preferred = context.locale == AppLocales.russian
        ? LocaleKeys.language_russian.tr()
        : LocaleKeys.language_english.tr();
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
    final rows = <Widget>[];
    final local = s.downloaded.where((e) {
      final terms = '${context.language(e.language)} ${e.language} ${e.name}'
          .toLowerCase();
      return query.every(terms.contains);
    });
    if (local.isNotEmpty) {
      rows.add(_SectionLabel(LocaleKeys.onDevice));
      for (final edition in local) {
        rows.add(
          EditionRow(
            edition: edition,
            selected:
                edition.id == current?.id && edition.tafsir == current?.tafsir,
            downloaded: true,
          ),
        );
      }
      if (languages.isNotEmpty) {
        rows.add(_SectionLabel(LocaleKeys.otherEditions));
      }
    }
    for (final language in languages) {
      final group = groups[language]!..sort((a, b) => a.name.compareTo(b.name));
      rows.add(
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(R.xs, R.xl, R.xs, R.s),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  language,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: R.s),
              Text(
                '${group.length}',
                style: TextStyle(color: context.paper.label),
              ),
            ],
          ),
        ),
      );
      for (final edition in group) {
        rows.add(EditionRow(edition: edition, selected: edition == current));
      }
    }
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxHeight < R.compactSheet ||
            MediaQuery.viewInsetsOf(context).bottom > 0;
        return FractionallySizedBox(
          heightFactor: compact ? 1 : R.editionSheet,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: R.l),
              child: Column(
                children: [
                  const SizedBox(height: R.m),
                  if (!compact) ...[
                    Container(
                      width: R.handle,
                      height: R.xs,
                      decoration: BoxDecoration(
                        color: context.colors.outline,
                        borderRadius: BorderRadius.circular(R.xs),
                      ),
                    ),
                    const SizedBox(height: R.s),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (type == Menu.translation
                                    ? LocaleKeys.translation
                                    : LocaleKeys.tafsir)
                                .tr(context: context),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: LocaleKeys.close.tr(context: context),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: R.s),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          onChanged: (q) => bloc.add(Lookup(q)),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: context.colors.primary.withValues(
                              alpha: .07,
                            ),
                            hintText: LocaleKeys.editionSearch.tr(
                              context: context,
                            ),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: s.query.isEmpty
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
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(R.l),
                              borderSide: BorderSide.none,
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
                  if (s.menuError != null && s.downloaded.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => bloc.add(Browse(type)),
                      icon: const Icon(Icons.refresh),
                      label: Text(
                        LocaleKeys.localEditions.tr(context: context),
                      ),
                    ),
                  Expanded(
                    child:
                        s.browsing ||
                            s.menu != type ||
                            (s.menuError != null && s.downloaded.isEmpty)
                        ? LoadStatus(
                            error: s.menuError,
                            retry: () {
                              input.clear();
                              bloc.add(Browse(type));
                            },
                          )
                        : rows.isEmpty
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
                        : ListView.builder(
                            key: ValueKey(s.query),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.only(bottom: R.l),
                            itemCount: rows.length,
                            itemBuilder: (_, i) => rows[i],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: R.m),
    child: Text(
      label.tr(context: context),
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: context.colors.primary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class EditionRow extends StatelessWidget {
  const EditionRow({
    super.key,
    required this.edition,
    required this.selected,
    this.downloaded = false,
  });
  final Edition edition;
  final bool selected, downloaded;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: R.s),
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: .10)
            : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.l),
          side: BorderSide(
            color: selected
                ? colors.primary
                : colors.outline.withValues(alpha: .65),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          selected: selected,
          title: Text(
            edition.name,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          subtitle: downloaded
              ? Text(context.language(edition.language))
              : null,
          trailing: Icon(
            selected
                ? Icons.check_circle
                : downloaded
                ? Icons.offline_pin_outlined
                : Icons.download_outlined,
            color: colors.primary,
            semanticLabel:
                (selected
                        ? LocaleKeys.selected
                        : downloaded
                        ? LocaleKeys.onDevice
                        : LocaleKeys.choose)
                    .tr(context: context),
          ),
          onTap: () {
            context.read<QuranReaderBloc>().add(SelectEdition(edition));
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}

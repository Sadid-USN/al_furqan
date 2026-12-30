import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../../core/reader/haptics.dart';
import 'failure_label.dart';
import 'verse_history_bloc.dart';
import 'wood_surface.dart';

class VerseHistoryList extends StatelessWidget {
  const VerseHistoryList({super.key, required this.onSearch});
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final history = context.watch<VerseHistoryBloc>();
    final state = history.state;
    final c = context.colors;
    return ListView(
      shrinkWrap: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: R.l, vertical: R.xs),
      children: [
        if (state.failure case final failure?)
          TextButton.icon(
            onPressed: hapticTap(() => history.add(LoadVerseHistory())),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(failure.labelKey.tr(context: context)),
          ),
        if (state.items.isNotEmpty)
          WoodCard(
            child: Column(
              children: [
                WoodSurface(
                  radius: 0,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: R.m,
                      end: R.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            LocaleKeys.recentVerseSearches.tr(context: context),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: c.woodInk,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: hapticTap(
                                () => history.add(ClearVerseHistory()),
                              ),
                              child: Text(
                                LocaleKeys.clearVerseHistory.tr(
                                  context: context,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final query in state.items)
                  Row(
                    key: ValueKey(query),
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: hapticTap(() => onSearch(query)),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: R.touch,
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: R.m,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.history_rounded,
                                    size: R.body,
                                    color: c.woodSecondary,
                                  ),
                                  const SizedBox(width: R.s),
                                  Expanded(
                                    child: Text(
                                      query,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textDirection:
                                          RegExp(r'[\u0600-\u06ff]')
                                              .hasMatch(query)
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(color: c.woodInk),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: LocaleKeys.deleteAudio.tr(context: context),
                        icon: const Icon(Icons.close_rounded, size: R.body),
                        onPressed: hapticTap(
                          () => history.add(ForgetQuery(query)),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization.dart';
import '../../../core/reader/design.dart';
import '../../domain/reader/audio.dart';
import '../../domain/reader/reader.dart';
import 'audio_bloc.dart';
import 'audio_downloads.dart';
import 'download_bloc.dart';
import 'failure_label.dart';
import 'reciters_bloc.dart';
import 'voice_sheet.dart';

part 'reciter_details.dart';

String _size(BuildContext c, int bytes) {
  final (unit, base) = bytes >= 1000000000
      ? (LocaleKeys.gbSize, 1000000000)
      : bytes >= 1000000
      ? (LocaleKeys.cacheSize, 1000000)
      : (LocaleKeys.kbSize, 1000);
  return unit.tr(
    context: c,
    args: [
      (bytes / base)
          .toStringAsFixed(base == 1000 ? 0 : 1)
          .replaceFirst('.', c.locale == AppLocales.russian ? ',' : '.'),
    ],
  );
}

class RecitersView extends StatelessWidget {
  const RecitersView({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (c) => RecitersBloc(
          c.read<ReaderRepository>(),
          c.read<DownloadBloc>().library,
        ),
      ),
      BlocProvider(create: (_) => FilterBloc<String>()),
    ],
    child: BlocListener<DownloadBloc, DownloadState>(
      listenWhen: (a, b) => a.busy != null && b.busy == null,
      listener: (c, s) => c.read<RecitersBloc>().add(MeasureStorage()),
      child: const _Catalog(),
    ),
  );
}

class _Catalog extends StatelessWidget {
  const _Catalog();
  @override
  Widget build(BuildContext context) {
    final state = context.watch<RecitersBloc>().state;
    final copies = context.select((DownloadBloc b) => b.state.copies);
    final filter = context.watch<FilterBloc<String>>().state;
    final voices = {
      for (final copy in copies.values) copy.voice.id: copy.voice,
      for (final voice in state.voices) voice.id: voice,
    }.values;
    final styles = voices.map((v) => v.style).whereType<String>().toSet();
    final shown = voices.where((v) {
      final haystack = [
        v.name,
        ?v.style,
        ?voiceStyle(v.style),
      ].join(' ').toLowerCase();
      return (filter.filter == null || v.style == filter.filter) &&
          filter.query.split(RegExp(r'\s+')).every(haystack.contains);
    }).toList();
    return _AudioList<String>(
      header: _Capacity(state.space),
      hint: LocaleKeys.voiceSearch,
      filters: {for (final style in styles) style: voiceStyle(style)!},
      loading: state.loading,
      failure: state.failure,
      count: shown.length,
      item: (c, i) {
        final voice = shown[i];
        final style = voiceStyle(voice.style);
        final bytes = state.space?.sizes.entries
            .where((e) => e.key.voice == voice.id)
            .fold<int>(0, (sum, e) => sum + e.value);
        final info = [?style, if (bytes != null && bytes > 0) _size(c, bytes)];
        return ListTile(
          title: Text(
            _voiceName(voice),
            style: Theme.of(c).textTheme.titleSmall,
          ),
          subtitle: info.isEmpty ? null : Text(info.join(' · ')),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Sample(voice),
              const Icon(Icons.chevron_right_rounded, size: R.icon),
            ],
          ),
          onTap: () {
            final catalog = c.read<RecitersBloc>();
            c.read<QuranAudioBloc>().add(StopPreview());
            Navigator.of(c).push<void>(
              MaterialPageRoute(
                builder: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: catalog),
                    BlocProvider(create: (_) => FilterBloc<AudioFilter>()),
                  ],
                  child: _ReciterDetails(voice),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

String _voiceName(Voice v) =>
    v.name.isEmpty ? '${LocaleKeys.voice.tr()} ${v.id}' : v.name;

class _Sample extends StatelessWidget {
  const _Sample(this.voice);
  final Voice voice;
  @override
  Widget build(BuildContext context) {
    final status = context.select(
      (QuranAudioBloc b) => b.state.preview == voice.id ? b.state.status : null,
    );
    final first = context.select(
      (RecitersBloc b) => b.state.chapters.firstOrNull,
    );
    final active = status == Playback.playing || status == Playback.loading;
    return IconButton(
      tooltip: (active ? LocaleKeys.stopSample : LocaleKeys.voiceSample).tr(
        context: context,
      ),
      style: IconButton.styleFrom(
        backgroundColor: context.colors.primary.withAlpha(20),
        foregroundColor: context.colors.primary,
      ),
      icon: status == Playback.loading
          ? const SizedBox.square(
              dimension: R.icon,
              child: CircularProgressIndicator(strokeWidth: R.trackHeight),
            )
          : Icon(
              active ? Icons.stop_rounded : Icons.volume_up_rounded,
              size: R.icon,
            ),
      onPressed: first == null
          ? null
          : () => context.read<QuranAudioBloc>().add(
              active
                  ? StopPreview()
                  : PreviewVoice(voice, (surah: first.number, ayah: 1)),
            ),
    );
  }
}

class _Capacity extends StatelessWidget {
  const _Capacity(this.space);
  final AudioSpace? space;
  @override
  Widget build(BuildContext context) {
    final disk = space;
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(R.radius),
        border: Border.all(color: colors.outline),
      ),
      padding: const EdgeInsets.all(R.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.storage_rounded, color: colors.primary, size: R.icon),
              const SizedBox(width: R.s),
              Expanded(
                child: Text(
                  disk == null
                      ? LocaleKeys.spaceMissing.tr(context: context)
                      : LocaleKeys.spaceFree.tr(
                          context: context,
                          args: [
                            _size(context, disk.free),
                            _size(context, disk.total),
                          ],
                        ),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (disk != null) ...[
            const SizedBox(height: R.m),
            LinearProgressIndicator(
              value: 1 - disk.free / disk.total,
              borderRadius: BorderRadius.circular(R.s),
              minHeight: R.s,
              backgroundColor: colors.primary.withAlpha(28),
            ),
            const SizedBox(height: R.s),
            Text(
              LocaleKeys.audioSize.tr(
                context: context,
                args: [
                  _size(context, disk.sizes.values.fold(0, (a, b) => a + b)),
                ],
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _AudioList<T> extends StatelessWidget {
  const _AudioList({
    required this.header,
    required this.filters,
    required this.hint,
    required this.item,
    required this.count,
    this.loading = false,
    this.failure,
  });
  final Widget header;
  final Map<T, String> filters;
  final String hint;
  final IndexedWidgetBuilder item;
  final int count;
  final bool loading;
  final Failure? failure;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bloc = context.read<FilterBloc<T>>();
    final selected = context.watch<FilterBloc<T>>().state.filter;
    final previewError = context.select(
      (QuranAudioBloc b) => b.state.preview == null ? null : b.state.error,
    );
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(R.l),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: R.m),
                TextField(
                  onChanged: (q) => bloc.add(SearchAudio(q)),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: colors.surface,
                    hintText: hint.tr(context: context),
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(R.l),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: R.s),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in <T?, String>{
                        null: LocaleKeys.showAll.tr(context: context),
                        ...filters,
                      }.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: R.s),
                          child: ChoiceChip(
                            label: Text(entry.value),
                            selected: entry.key == selected,
                            showCheckmark: false,
                            selectedColor: colors.primary,
                            backgroundColor: colors.surface,
                            labelStyle: TextStyle(
                              color: entry.key == selected
                                  ? colors.onPrimary
                                  : colors.onSurface,
                            ),
                            onSelected: (_) =>
                                bloc.add(SelectFilter<T>(entry.key)),
                          ),
                        ),
                    ],
                  ),
                ),
                if (loading) const LinearProgressIndicator(),
                if (failure != null) ...[
                  Text(
                    (count > 0 ? LocaleKeys.localOnly : failure!.labelKey).tr(
                      context: context,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.read<RecitersBloc>().add(LoadCatalog()),
                    child: Text(LocaleKeys.retry.tr(context: context)),
                  ),
                ],
                if (previewError != null)
                  Text(
                    previewError.labelKey.tr(context: context),
                    style: TextStyle(color: colors.error),
                  ),
                if (count == 0 && !loading && failure == null)
                  Padding(
                    padding: const EdgeInsets.all(R.xl),
                    child: Text(
                      LocaleKeys.noMatches.tr(context: context),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(R.l, 0, R.l, R.xl),
          sliver: SliverList.builder(
            itemCount: count,
            itemBuilder: (c, i) => Material(
              color: colors.surface,
              borderRadius: BorderRadius.vertical(
                top: i == 0 ? const Radius.circular(R.radius) : Radius.zero,
                bottom: i == count - 1
                    ? const Radius.circular(R.radius)
                    : Radius.zero,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  if (i > 0)
                    Divider(
                      height: R.rule,
                      indent: R.l,
                      endIndent: R.l,
                      color: colors.outline.withAlpha(130),
                    ),
                  item(c, i),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

part of 'reciters_view.dart';

class _ReciterDetails extends StatelessWidget {
  const _ReciterDetails(this.voice);
  final Voice voice;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final catalog = context.watch<RecitersBloc>().state;
    final download = context.watch<DownloadBloc>().state;
    final filters = context.watch<FilterBloc<AudioFilter>>().state;
    final busy = download.busy != null;
    AudioKey key(Chapter ch) => (voice: voice.id, surah: ch.number);
    AudioFilter status(Chapter ch) => download.queue.contains(key(ch))
        ? AudioFilter.queued
        : download.copies[key(ch)]?.count == ch.count
        ? AudioFilter.saved
        : AudioFilter.missing;
    final missing = catalog.chapters
        .where((c) => status(c) == AudioFilter.missing)
        .toList();
    final shown = catalog.chapters.where((ch) {
      final match = filters.filter == null || status(ch) == filters.filter;
      return match &&
          [
            ch.name,
            ch.english,
            ch.transliteration,
            ch.meaning,
            '${ch.number}',
          ].join(' ').toLowerCase().contains(filters.query);
    }).toList();
    final hasCopies = download.copies.keys.any((k) => k.voice == voice.id);
    final style = voiceStyle(voice.style);
    final job = download.busy;
    final current = job is SaveSurah && job.voice.id == voice.id ? job : null;
    final saved = catalog.chapters
        .where((c) => status(c) == AudioFilter.saved)
        .length;
    final queued = download.queue.where((k) => k.voice == voice.id).length;
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) context.read<QuranAudioBloc>().add(StopPreview());
      },
      child: Scaffold(
        appBar: WoodAppBar(
          title: LocaleKeys.chapters.tr(context: context),
          actions: [
            if (hasCopies)
              IconButton(
                tooltip: LocaleKeys.deleteVoice.tr(context: context),
                onPressed: hapticTap(
                  busy ? null : () => confirmRemoval(context, voice),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
        body: SafeArea(
          child: _AudioList<AudioFilter>(
            hint: LocaleKeys.search,
            header: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.voiceLabel(voice),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (style != null)
                        Text(style, style: TextStyle(color: colors.primary)),
                    ],
                  ),
                ),
                _Sample(voice),
              ],
            ),
            filters: {
              AudioFilter.queued:
                  '${LocaleKeys.pendingAudio.tr(context: context)} · $queued',
              AudioFilter.saved:
                  '${LocaleKeys.onDevice.tr(context: context)} · $saved',
              AudioFilter.missing:
                  '${LocaleKeys.notSaved.tr(context: context)} · ${missing.length}',
            },
            count: shown.length,
            loading: catalog.loading && catalog.chapters.isEmpty,
            failure: catalog.chapters.isEmpty ? catalog.failure : null,
            item: (c, i) {
              final chapter = shown[i];
              final copy = download.copies[key(chapter)];
              final size = catalog.space?.sizes[key(chapter)];
              final done = status(chapter) == AudioFilter.saved;
              final title = chapter.transliteration;
              final info = [
                if (size != null) _size(c, size),
                if (!done && copy != null)
                  LocaleKeys.partialAudio.tr(
                    context: c,
                    args: ['${copy.count}', '${chapter.count}'],
                  ),
              ];
              final active = current?.key == key(chapter);
              return Stack(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      radius: R.l,
                      backgroundColor: colors.primary.withAlpha(20),
                      child: Text(
                        '${chapter.number}',
                        style: Theme.of(c).textTheme.labelMedium
                            ?.copyWith(color: colors.primary),
                      ),
                    ),
                    title: Text(title),
                    subtitle: info.isEmpty ? null : Text(info.join(' · ')),
                    trailing: active
                        ? AudioDownloadRing(job: current!, showCancelIcon: true)
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (copy != null)
                                IconButton(
                                  tooltip: LocaleKeys.removeSurah.tr(
                                    context: c,
                                  ),
                                  onPressed: hapticTap(
                                    busy
                                        ? null
                                        : () => confirmRemoval(
                                            c,
                                            voice,
                                            number: chapter.number,
                                            title: title,
                                          ),
                                  ),
                                  icon: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: busy
                                          ? colors.outline
                                          : colors.recordingRemoval,
                                    ),
                                    child: Icon(
                                      Icons.remove_rounded,
                                      size: R.icon,
                                      color: colors.onRecordingRemoval,
                                    ),
                                  ),
                                ),
                              if (!done &&
                                  status(chapter) == AudioFilter.queued)
                                const Icon(Icons.schedule_rounded)
                              else if (!done)
                                IconButton(
                                  tooltip: LocaleKeys.download.tr(context: c),
                                  onPressed: hapticTap(
                                    busy
                                        ? null
                                        : () => c.read<DownloadBloc>().add(
                                            SaveSurah(voice, chapter),
                                          ),
                                  ),
                                  icon: const Icon(Icons.download_rounded),
                                ),
                            ],
                          ),
                  ),
                  if (active)
                    Positioned(
                      left: R.l,
                      right: R.l,
                      bottom: 0,
                      child: ExcludeSemantics(
                        child: LinearProgressIndicator(
                          minHeight: R.trackHeight,
                          value: download.completed / chapter.count,
                          color: colors.primary,
                          backgroundColor: colors.primary.withAlpha(28),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(R.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (download.failure case final error?)
                  Text(
                    (download.wifiRequired
                            ? LocaleKeys.wifiRequired
                            : error.labelKey)
                        .tr(context: context),
                    style: TextStyle(color: colors.error),
                  ),
                if (current != null &&
                    (queued > 1 || !shown.contains(current.chapter))) ...[
                  Text(
                    '${current.chapter.transliteration} · ${download.completed}/${current.chapter.count}',
                  ),
                  TextButton.icon(
                    onPressed: hapticTap(
                      () => context.read<DownloadBloc>().add(CancelAudio()),
                    ),
                    icon: const Icon(Icons.close),
                    label: Text(LocaleKeys.stopDownload.tr(context: context)),
                  ),
                ] else if (current == null && missing.isNotEmpty)
                  WoodAction(
                    icon: Icons.download_for_offline_outlined,
                    label:
                        '${LocaleKeys.saveAll.tr(context: context)} · ${missing.length}',
                    onPressed: busy
                        ? null
                        : () => _confirmBatch(context, voice, missing),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmBatch(
  BuildContext context,
  Voice voice,
  List<Chapter> chapters,
) async {
  final bloc = context.read<DownloadBloc>();
  final catalog = context.read<RecitersBloc>();
  catalog.add(MeasureStorage());
  final allow = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.woodSheet,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(R.corner)),
    ),
    builder: (_) => BlocProvider.value(
      value: catalog,
      child: BlocProvider(
        create: (_) => DownloadOptionsBloc(),
        child: WoodTheme(child: _Confirmation(voice, chapters)),
      ),
    ),
  );
  if (allow != null && !bloc.isClosed && bloc.state.busy == null) {
    bloc.add(SaveSelection(voice, chapters, mobile: allow));
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation(this.voice, this.chapters);
  final Voice voice;
  final List<Chapter> chapters;
  @override
  Widget build(BuildContext context) {
    final mobile = context.watch<DownloadOptionsBloc>().state;
    final space = context.watch<RecitersBloc>().state.space;
    final colors = context.colors;
    final title = chapters.length == 1
        ? chapters.first.transliteration
        : LocaleKeys.saveChapters.tr(
            context: context,
            args: ['${chapters.length}'],
          );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WoodSurface(
              radius: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(R.l, R.s, R.l, R.l),
                child: Column(
                  children: [
                    Container(
                      width: R.handle,
                      height: R.xs,
                      decoration: BoxDecoration(
                        color: colors.woodInk.withAlpha(100),
                        borderRadius: BorderRadius.circular(R.xs),
                      ),
                    ),
                    const SizedBox(height: R.m),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.downloading_rounded, color: colors.woodInk),
                        const SizedBox(width: R.s),
                        Flexible(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontFamily: R.librarySerif,
                                  fontFamilyFallback: R.libraryFallback,
                                  fontWeight: FontWeight.bold,
                                  color: colors.woodInk,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: R.xs),
                    Text(
                      recordingName(context, voice),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.woodInk),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(R.l),
              child: Column(
                children: [
                  _Capacity(space),
                  WoodSwitchTile(
                    title: Text(LocaleKeys.mobileData.tr(context: context)),
                    value: mobile,
                    onChanged: (v) =>
                        context.read<DownloadOptionsBloc>().add(AllowMobile(v)),
                  ),
                  Text(
                    LocaleKeys.batchNote.tr(context: context),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: R.l),
                  WoodAction(
                    icon: Icons.download_for_offline_outlined,
                    label: LocaleKeys.startDownload.tr(context: context),
                    onPressed: () => Navigator.pop(context, mobile),
                  ),
                  const SizedBox(height: R.s),
                  TextButton(
                    onPressed: hapticTap(() => Navigator.pop(context)),
                    child: Text(LocaleKeys.cancelButton.tr(context: context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

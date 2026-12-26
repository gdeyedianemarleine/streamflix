import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/download_item.dart';
import '../models/episode.dart';
import '../models/media_item.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../providers/downloads_state.dart';
import '../widgets/media_carousel.dart';
import '../widgets/rating_buttons.dart';
import '../widgets/trailer_preview_modal.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  final MediaItem item;

  const DetailScreen({super.key, required this.item});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late int _selectedSeason;

  List<int> get _availableSeasons {
    final fromEpisodes = widget.item.episodes
        .map((e) => e.seasonNumber)
        .toSet()
        .toList()
      ..sort();
    if (fromEpisodes.isNotEmpty) {
      final maxSeason = widget.item.seasonCount > fromEpisodes.last
          ? widget.item.seasonCount
          : fromEpisodes.last;
      return List.generate(maxSeason, (i) => i + 1);
    }
    return List.generate(
      widget.item.seasonCount > 0 ? widget.item.seasonCount : 1,
      (i) => i + 1,
    );
  }

  List<EpisodeItem> get _filteredEpisodes {
    final all = widget.item.episodes;
    if (all.isEmpty) return const [];
    final matching =
        all.where((e) => e.seasonNumber == _selectedSeason).toList();
    return matching.isNotEmpty ? matching : all;
  }

  @override
  void initState() {
    super.initState();
    _selectedSeason = _availableSeasons.first;
  }

  void _openPlayer(BuildContext context, {int season = 1, int episode = 1}) {
    context.read<AppState>().markAsWatching(widget.item, progress: 0.3);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          item: widget.item,
          season: season,
          episode: episode,
        ),
      ),
    );
  }

  void _openTrailer(BuildContext context, List<MediaItem> similar) {
    final previewItems = [widget.item, ...similar];
    TrailerPreviewModal.show(
      context,
      items: previewItems,
      initialIndex: 0,
      onWatch: (selected) {
        context.read<AppState>().markAsWatching(selected, progress: 0.25);
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PlayerScreen(item: selected)),
        );
      },
      onShare: (selected) => _shareItem(context, selected),
    );
  }

  void _shareItem(BuildContext context, MediaItem item) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lien de « ${item.title} » copié pour le partage.'),
      ),
    );
  }

  void _handleDownloadAction(
    BuildContext context,
    DownloadsState downloads, {
    int? season,
    int? episode,
    String? episodeTitle,
  }) {
    final existing = downloads.getByMediaId(widget.item.id);
    if (existing == null) {
      downloads.startDownload(
        widget.item,
        season: season,
        episode: episode,
        episodeTitle: episodeTitle,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Téléchargement de « ${widget.item.title} » lancé.'),
        ),
      );
      return;
    }

    switch (existing.status) {
      case DownloadStatus.downloading:
        downloads.pauseDownload(widget.item.id);
        break;
      case DownloadStatus.paused:
      case DownloadStatus.queued:
        downloads.resumeDownload(widget.item.id);
        break;
      case DownloadStatus.completed:
        showModalBottomSheet<void>(
          context: context,
          backgroundColor: AppTheme.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.play_circle_fill_rounded,
                      color: AppTheme.primaryRed,
                    ),
                    title: const Text('Lire hors ligne'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openPlayer(
                        context,
                        season: existing.season ?? 1,
                        episode: existing.episode ?? 1,
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.textSecondary,
                    ),
                    title: const Text('Supprimer le téléchargement'),
                    onTap: () {
                      Navigator.pop(ctx);
                      downloads.removeDownload(widget.item.id);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final appState = context.watch<AppState>();
    final accountState = context.watch<AccountState>();
    final downloadsState = context.watch<DownloadsState>();

    final saved = appState.isInMyList(item.id);
    final similar = appState.similarTo(item);
    final currentRating = accountState.getRating(item.id);
    final downloadItem = downloadsState.getByMediaId(item.id);
    final seasons = _availableSeasons;
    final episodes = _filteredEpisodes;
    final pad = Responsive.horizontalPadding(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: Responsive.isMobile(context) ? 310 : 390,
            pinned: true,
            backgroundColor: AppTheme.background,
            actions: [
              IconButton(
                tooltip: 'Partager',
                onPressed: () => _shareItem(context, item),
                icon: const Icon(Icons.share_rounded),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: item.backdropUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 1080,
                    fadeInDuration: const Duration(milliseconds: 200),
                    placeholder: (_, __) => Container(color: AppTheme.surface),
                    errorWidget: (_, __, ___) =>
                        Container(color: AppTheme.surfaceElevated),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x990D0D0F),
                          Color(0x220D0D0F),
                          Color(0xEE0D0D0F),
                          AppTheme.background,
                        ],
                        stops: [0.0, 0.35, 0.82, 1.0],
                      ),
                    ),
                  ),
                  Center(
                    child: Material(
                      color: AppTheme.primaryRed.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      elevation: 8,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _openPlayer(context),
                        child: const Padding(
                          padding: EdgeInsets.all(16),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _MetaPill(
                        label: item.type.labelFr.toUpperCase(),
                        accent: true,
                      ),
                      _MetaPill(label: item.quality),
                      _MetaPill(label: item.language),
                      if (downloadItem?.status == DownloadStatus.completed)
                        const _MetaPill(
                          label: 'HORS LIGNE',
                          color: AppTheme.success,
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppTheme.gold,
                            size: 17,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${item.rating.toStringAsFixed(1)} / 10',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.title,
                    style: Theme.of(context)
                        .textTheme
                        .displaySmall
                        ?.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item.year} • ${item.duration} • ${item.genres.join(', ')}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Audio & Subtitles info row
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.divider),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.subtitles_rounded,
                          color: AppTheme.textSecondary,
                          size: 17,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Audio : VF / VOSTFR  •  Sous-titres : FR, EN',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Primary Play CTA
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openPlayer(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 25),
                      label: Text(
                        item.type == MediaType.movie
                            ? 'Regarder'
                            : 'Lire S$_selectedSeason • Ép. 1',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Download button wired to DownloadsState
                  _DownloadButton(
                    downloadItem: downloadItem,
                    onPressed: () =>
                        _handleDownloadAction(context, downloadsState),
                  ),
                  const SizedBox(height: 10),
                  // Trailer preview & Ma Liste row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openTrailer(context, similar),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppTheme.surfaceElevated,
                            side: const BorderSide(color: AppTheme.divider),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.bolt_rounded,
                            color: AppTheme.primaryRed,
                            size: 20,
                          ),
                          label: const Text(
                            'Bande-annonce',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => appState.toggleMyList(item),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppTheme.surfaceElevated,
                            side: BorderSide(
                              color: saved
                                  ? AppTheme.primaryRed
                                  : AppTheme.divider,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(
                            saved ? Icons.check_rounded : Icons.add_rounded,
                          ),
                          label: Text(
                            saved ? 'Dans Ma Liste' : 'Ma Liste',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // RatingButtons wired to AccountState
                  RatingButtons(
                    currentRating: currentRating,
                    onRate: (value) => accountState.setRating(item.id, value),
                    onShare: () => _shareItem(context, item),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Synopsis',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.synopsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14.5,
                      height: 1.55,
                    ),
                  ),
                  // Season selector & Episodes
                  if (item.episodes.isNotEmpty ||
                      item.type != MediaType.movie) ...[
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Épisodes (${episodes.length})',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontSize: 18),
                          ),
                        ),
                        if (seasons.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.divider),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: _selectedSeason,
                                dropdownColor: AppTheme.surfaceElevated,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                                items: seasons
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text('Saison $s'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _selectedSeason = value);
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...episodes.map(
                      (ep) => _EpisodeTile(
                        episode: ep,
                        downloadItem: downloadItem,
                        onTap: () => _openPlayer(
                          context,
                          season: ep.seasonNumber,
                          episode: ep.episodeNumber,
                        ),
                        onDownload: () => _handleDownloadAction(
                          context,
                          downloadsState,
                          season: ep.seasonNumber,
                          episode: ep.episodeNumber,
                          episodeTitle: ep.title,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
          if (similar.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: MediaCarousel(
                  title: 'Titres similaires',
                  items: similar,
                  onItemTap: (selected) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => DetailScreen(item: selected),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DownloadButton extends StatelessWidget {
  final DownloadItem? downloadItem;
  final VoidCallback onPressed;

  const _DownloadButton({
    required this.downloadItem,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final status = downloadItem?.status;
    final progress = downloadItem?.progress ?? 0.0;

    IconData icon = Icons.download_rounded;
    String label = 'Télécharger';
    Color bg = AppTheme.surfaceElevated;
    Color fg = Colors.white;

    if (status == DownloadStatus.downloading) {
      icon = Icons.pause_rounded;
      label = 'Téléchargement ${(progress * 100).round()} % • Pause';
      bg = AppTheme.surfaceElevated;
    } else if (status == DownloadStatus.paused) {
      icon = Icons.play_arrow_rounded;
      label = 'En pause (${(progress * 100).round()} %) • Reprendre';
      bg = AppTheme.surfaceElevated;
    } else if (status == DownloadStatus.completed) {
      icon = Icons.download_done_rounded;
      label = 'Téléchargé';
      bg = AppTheme.success.withValues(alpha: 0.18);
      fg = AppTheme.success;
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: status == DownloadStatus.completed
                  ? AppTheme.success.withValues(alpha: 0.5)
                  : AppTheme.divider,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (status == DownloadStatus.downloading ||
                status == DownloadStatus.paused) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: Colors.white12,
                  color: status == DownloadStatus.paused
                      ? AppTheme.gold
                      : AppTheme.primaryRed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final bool accent;
  final Color? color;

  const _MetaPill({
    required this.label,
    this.accent = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color != null
        ? color!.withValues(alpha: 0.2)
        : (accent ? AppTheme.primaryRed : AppTheme.surfaceElevated);
    final fg = color ?? Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: color != null
            ? Border.all(color: color!.withValues(alpha: 0.45))
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  final EpisodeItem episode;
  final DownloadItem? downloadItem;
  final VoidCallback onTap;
  final VoidCallback onDownload;

  const _EpisodeTile({
    required this.episode,
    required this.downloadItem,
    required this.onTap,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final isThisEpisode = downloadItem != null &&
        downloadItem!.season == episode.seasonNumber &&
        downloadItem!.episode == episode.episodeNumber;

    IconData dlIcon = Icons.download_outlined;
    Color dlColor = AppTheme.textSecondary;
    if (isThisEpisode) {
      if (downloadItem!.status == DownloadStatus.completed) {
        dlIcon = Icons.download_done_rounded;
        dlColor = AppTheme.success;
      } else if (downloadItem!.status == DownloadStatus.downloading) {
        dlIcon = Icons.downloading_rounded;
        dlColor = AppTheme.primaryRed;
      } else if (downloadItem!.status == DownloadStatus.paused) {
        dlIcon = Icons.pause_circle_outline_rounded;
        dlColor = AppTheme.gold;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            '${episode.episodeNumber}',
            style: const TextStyle(
              color: AppTheme.primaryRed,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        title: Text(
          episode.title,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${episode.duration} • ${episode.synopsis}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Télécharger l\'épisode',
              onPressed: onDownload,
              icon: Icon(dlIcon, color: dlColor, size: 22),
            ),
            const Icon(
              Icons.play_circle_fill_rounded,
              color: Colors.white,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

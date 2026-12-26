import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/episode.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';
import '../widgets/media_carousel.dart';
import 'player_screen.dart';

class DetailScreen extends StatelessWidget {
  final MediaItem item;

  const DetailScreen({super.key, required this.item});

  void _openPlayer(BuildContext context, {int season = 1, int episode = 1}) {
    context.read<AppState>().markAsWatching(item, progress: 0.3);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          item: item,
          season: season,
          episode: episode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final saved = state.isInMyList(item.id);
    final similar = state.similarTo(item);
    final pad = Responsive.horizontalPadding(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: Responsive.isMobile(context) ? 310 : 380,
            pinned: true,
            backgroundColor: AppTheme.background,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: item.backdropUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppTheme.surface),
                    errorWidget: (_, __, ___) => Container(color: AppTheme.surfaceElevated),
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
                          child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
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
                      _MetaPill(label: item.type.labelFr.toUpperCase(), accent: true),
                      _MetaPill(label: item.quality),
                      _MetaPill(label: item.language),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: AppTheme.gold, size: 17),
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
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item.year} • ${item.duration} • ${item.genres.join(', ')}',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13.5),
                  ),
                  const SizedBox(height: 18),
                  // CTAs
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _openPlayer(context),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 24),
                          label: Text(
                            item.type == MediaType.movie ? 'Regarder' : 'Lire Ép. 1',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () => state.toggleMyList(item),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: AppTheme.surfaceElevated,
                          side: BorderSide(
                            color: saved ? AppTheme.primaryRed : AppTheme.divider,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(saved ? Icons.check_rounded : Icons.add_rounded),
                        label: Text(saved ? 'Ajouté' : 'Ma Liste'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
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
                  if (item.episodes.isNotEmpty) ...[
                    const SizedBox(height: 26),
                    Text(
                      'Épisodes (${item.episodes.length})',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 12),
                    ...item.episodes.map(
                      (ep) => _EpisodeTile(
                        episode: ep,
                        onTap: () => _openPlayer(
                          context,
                          season: ep.seasonNumber,
                          episode: ep.episodeNumber,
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
                      MaterialPageRoute(builder: (_) => DetailScreen(item: selected)),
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

class _MetaPill extends StatelessWidget {
  final String label;
  final bool accent;

  const _MetaPill({required this.label, this.accent = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent ? AppTheme.primaryRed : AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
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
  final VoidCallback onTap;

  const _EpisodeTile({required this.episode, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
        trailing: const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 30),
      ),
    );
  }
}

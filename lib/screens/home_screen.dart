import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';
import '../widgets/category_chips.dart';
import '../widgets/continue_watching_row.dart';
import '../widgets/hero_banner.dart';
import '../widgets/media_carousel.dart';
import '../widgets/shimmer_loader.dart';
import 'detail_screen.dart';
import 'player_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<MediaType> onOpenCategory;

  const HomeScreen({super.key, required this.onOpenCategory});

  void _openDetail(BuildContext context, MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
    );
  }

  void _openPlayer(BuildContext context, MediaItem item) {
    context.read<AppState>().markAsWatching(item, progress: 0.35);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlayerScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.isLoading) {
      return const HomeShimmerLoader();
    }

    final movies = state.filterByGenre(state.movies);
    final series = state.filterByGenre(state.series);
    final anime = state.filterByGenre(state.anime);
    final continueItems = state.continueWatching;
    final pad = Responsive.horizontalPadding(context);

    return RefreshIndicator(
      color: AppTheme.primaryRed,
      backgroundColor: AppTheme.surface,
      onRefresh: state.refresh,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                HeroBanner(
                  items: state.featuredItems,
                  onPlay: (item) => _openPlayer(context, item),
                  onInfo: (item) => _openDetail(context, item),
                  onToggleList: state.toggleMyList,
                  isInMyList: state.isInMyList,
                ),
                // Top transparent brand bar
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: pad, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                              children: [
                                TextSpan(
                                  text: 'WAVE',
                                  style: TextStyle(color: AppTheme.primaryRed),
                                ),
                                TextSpan(
                                  text: 'FLIX',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: state.isFromLiveApi
                                  ? AppTheme.success.withValues(alpha: 0.6)
                                  : Colors.white24,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: state.isFromLiveApi
                                      ? AppTheme.success
                                      : AppTheme.gold,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                state.isFromLiveApi ? 'Live' : 'Catalogue',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 20),
              child: CategoryChips(
                genres: state.availableGenres,
                selectedGenre: state.selectedGenre,
                onSelected: state.setGenre,
              ),
            ),
          ),
          if (continueItems.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: ContinueWatchingRow(
                  items: continueItems,
                  onPlay: (item) => _openPlayer(context, item),
                  onRemove: (item) => state.removeFromHistory(item.id),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: MediaCarousel(
                title: 'Films Tendance',
                items: movies,
                onItemTap: (item) => _openDetail(context, item),
                onSeeAll: () => onOpenCategory(MediaType.movie),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: MediaCarousel(
                title: 'Séries Tendance',
                items: series,
                onItemTap: (item) => _openDetail(context, item),
                onSeeAll: () => onOpenCategory(MediaType.series),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: MediaCarousel(
                title: 'Animes Populaires',
                items: anime,
                onItemTap: (item) => _openDetail(context, item),
                onSeeAll: () => onOpenCategory(MediaType.anime),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

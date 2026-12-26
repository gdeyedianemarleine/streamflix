import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/live_channel.dart';
import '../models/media_item.dart';
import '../models/notification_item.dart';
import '../models/user_profile.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../widgets/category_chips.dart';
import '../widgets/continue_watching_row.dart';
import '../widgets/hero_banner.dart';
import '../widgets/ig_feed_post.dart';
import '../widgets/ig_stories_row.dart';
import '../widgets/media_carousel.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/top_ten_carousel.dart';
import '../widgets/trailer_preview_modal.dart';
import 'actors_screen.dart';
import 'calendar_screen.dart';
import 'categories_screen.dart';
import 'collections_screen.dart';
import 'detail_screen.dart';
import 'games_screen.dart';
import 'live_watch_screen.dart';
import 'notifications_screen.dart';
import 'player_screen.dart';
import 'profiles_screen.dart';
import 'watch_party_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<MediaType>? onOpenCategory;
  final VoidCallback? onOpenSearch;

  const HomeScreen({
    super.key,
    this.onOpenCategory,
    this.onOpenSearch,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _liveKey = GlobalKey();
  final Set<String> _likedIds = <String>{};
  bool _isFeedMode = true;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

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

  void _toggleLike(String id) {
    setState(() {
      if (_likedIds.contains(id)) {
        _likedIds.remove(id);
      } else {
        _likedIds.add(id);
      }
    });
  }

  void _shareItem(BuildContext context, MediaItem item) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lien de « ${item.title} » copié pour le partage.'),
      ),
    );
  }

  void _showCastSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.cast_connected_rounded,
                    color: AppTheme.primaryRed,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Diffuser sur un appareil',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Recherche d\'écrans compatibles Chromecast / AirPlay sur votre réseau Wi-Fi…',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.surfaceElevated,
                  child: Icon(Icons.tv_rounded, color: AppTheme.textPrimary),
                ),
                title: const Text('TV du salon'),
                subtitle: const Text(
                  'Prête pour la diffusion',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Connexion à « TV du salon » en cours…'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openTrailers(
    BuildContext context,
    List<MediaItem> items, {
    int initialIndex = 0,
  }) {
    if (items.isEmpty) return;
    TrailerPreviewModal.show(
      context,
      items: items,
      initialIndex: initialIndex,
      onWatch: (selected) => _openPlayer(context, selected),
      onShare: (selected) => _shareItem(context, selected),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Consumer<AccountState>(
          builder: (ctx, state, __) => NotificationsScreen(
            notifications: state.notifications.map(_mapNotification).toList(),
            onMarkAsRead: state.markNotificationRead,
            onMarkAllRead: state.markAllRead,
          ),
        ),
      ),
    );
  }

  AppNotificationItem _mapNotification(NotificationItem n) {
    IconData icon = Icons.notifications_rounded;
    Color accent = AppTheme.primaryRed;
    String category = 'Info';
    switch (n.type) {
      case 'release':
        icon = Icons.live_tv_rounded;
        accent = AppTheme.primaryRed;
        category = 'Sortie';
        break;
      case 'recommendation':
        icon = Icons.auto_awesome_rounded;
        accent = AppTheme.accentPurple;
        category = 'Pour vous';
        break;
      case 'catalog':
        icon = Icons.movie_creation_rounded;
        accent = AppTheme.gold;
        category = 'Catalogue';
        break;
      case 'billing':
        icon = Icons.verified_rounded;
        accent = AppTheme.success;
        category = 'Compte';
        break;
    }
    return AppNotificationItem(
      id: n.id,
      title: n.title,
      message: n.subtitle,
      timeLabel: n.dateLabel,
      category: category,
      icon: icon,
      accentColor: accent,
      isRead: n.isRead,
    );
  }

  void _openProfiles(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ProfilesScreen(showAppBar: true),
      ),
    );
  }

  Future<void> _showLiveChannelDialog(
    BuildContext context,
    LiveChannel channel,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppTheme.primaryRed,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                channel.name,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'En ce moment (${channel.category})',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              channel.currentShow,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.visibility_rounded,
                  color: AppTheme.textSecondary,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  '${channel.formattedViewers} spectateurs en direct',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse(channel.streamUrl);
              final launched = await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Impossible d\'ouvrir le flux WaveFlix Live.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Regarder'),
          ),
        ],
      ),
    );
  }

  List<MediaItem> _buildFeedItems(AppState state) {
    final seen = <String>{};
    final result = <MediaItem>[];
    for (final item in state.filterByGenre(state.featuredItems)) {
      if (seen.add(item.id)) result.add(item);
    }
    for (final item in state.filterByGenre(state.allMedia)) {
      if (seen.add(item.id)) result.add(item);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final account = context.watch<AccountState>();

    if (state.isLoading) {
      return const HomeShimmerLoader();
    }

    final movies = state.filterByGenre(state.movies);
    final series = state.filterByGenre(state.series);
    final anime = state.filterByGenre(state.anime);
    final feedItems = _buildFeedItems(state);
    final storiesItems = [
      ...state.featuredItems,
      ...state.allMedia.where(
        (m) => !state.featuredItems.any((f) => f.id == m.id),
      ),
    ].take(16).toList();
    final continueItems = state.continueWatching;
    final myList = state.myList;
    final topTen = [...state.allMedia]
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final profile = account.activeProfile;
    final pad = Responsive.horizontalPadding(context);

    return RefreshIndicator(
      color: AppTheme.primaryRed,
      backgroundColor: AppTheme.surface,
      onRefresh: state.refresh,
      child: CustomScrollView(
        controller: _scrollController,
        cacheExtent: 600,
        slivers: [
          // Clean Instagram-style pinned top AppBar
          SliverAppBar(
            pinned: true,
            floating: true,
            backgroundColor: AppTheme.background.withValues(alpha: 0.96),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: pad,
            title: RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 22,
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
            actions: [
              IconButton(
                tooltip: 'Diffuser',
                onPressed: () => _showCastSheet(context),
                icon: const Icon(
                  Icons.cast_rounded,
                  color: AppTheme.textPrimary,
                  size: 23,
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => _openNotifications(context),
                    icon: const Icon(
                      Icons.favorite_border_rounded,
                      color: AppTheme.textPrimary,
                      size: 24,
                    ),
                  ),
                  if (account.unreadCount > 0)
                    Positioned(
                      right: 8,
                      top: 9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.5,
                          vertical: 1.2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTheme.background,
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          account.unreadCount > 9
                              ? '9+'
                              : '${account.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(left: 4, right: pad),
                child: GestureDetector(
                  onTap: () => _openProfiles(context),
                  child: Tooltip(
                    message: 'Profil : ${profile.name}',
                    child: Container(
                      width: 34,
                      height: 34,
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppTheme.storyGradient,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.background,
                        ),
                        child: CircleAvatar(
                          backgroundColor: Color(profile.avatarColorValue),
                          child: Icon(
                            UserProfile.iconFromCode(profile.avatarIconCode),
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(0.8),
              child: Divider(
                height: 0.8,
                thickness: 0.8,
                color: AppTheme.divider,
              ),
            ),
          ),

          // Instagram Stories row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: IgStoriesRow(
                items: storiesItems,
                onStoryTap: (item) {
                  final idx = storiesItems.indexWhere((m) => m.id == item.id);
                  _openTrailers(
                    context,
                    storiesItems,
                    initialIndex: idx < 0 ? 0 : idx,
                  );
                },
              ),
            ),
          ),

          // Kids-mode banner
          if (profile.isKids)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 6, pad, 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.success.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.child_care_rounded,
                        color: AppTheme.success,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Mode Enfants actif • Contenu adapté à la famille',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openProfiles(context),
                        child: const Text(
                          'Changer',
                          style: TextStyle(
                            color: AppTheme.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Quick pill shortcuts bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Row(
                  children: [
                    _QuickShortcutPill(
                      icon: Icons.movie_rounded,
                      label: 'Films',
                      onTap: () => widget.onOpenCategory?.call(MediaType.movie),
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.tv_rounded,
                      label: 'Séries',
                      onTap: () =>
                          widget.onOpenCategory?.call(MediaType.series),
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.auto_awesome_rounded,
                      label: 'Animes',
                      onTap: () => widget.onOpenCategory?.call(MediaType.anime),
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.filter_list_rounded,
                      label: 'Filtres',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CategoriesScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.collections_bookmark_rounded,
                      label: 'Sagas',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CollectionsScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.person_search_rounded,
                      label: 'Acteurs',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ActorsScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.live_tv_rounded,
                      label: 'WaveFlix Live',
                      accent: true,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LiveWatchScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.groups_rounded,
                      label: 'Watch Party',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const WatchPartyScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.calendar_month_rounded,
                      label: 'Calendrier',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CalendarScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.sports_esports_rounded,
                      label: 'Jeux',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GamesScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Toggleable view mode pills: Feed vs Carrousels
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 10, pad, 6),
              child: Row(
                children: [
                  _ViewModePill(
                    icon: Icons.dynamic_feed_rounded,
                    label: 'Feed',
                    selected: _isFeedMode,
                    onTap: () => setState(() => _isFeedMode = true),
                  ),
                  const SizedBox(width: 8),
                  _ViewModePill(
                    icon: Icons.view_carousel_rounded,
                    label: 'Carrousels',
                    selected: !_isFeedMode,
                    onTap: () => setState(() => _isFeedMode = false),
                  ),
                ],
              ),
            ),
          ),

          // Genre chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 12),
              child: CategoryChips(
                genres: state.availableGenres,
                selectedGenre: state.selectedGenre,
                onSelected: state.setGenre,
              ),
            ),
          ),

          if (_isFeedMode) ...[
            if (feedItems.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                  child: Center(
                    child: Text(
                      'Aucun titre trouvé pour ce genre.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: feedItems.length,
                itemBuilder: (context, index) {
                  final item = feedItems[index];
                  return IgFeedPost(
                    item: item,
                    isLiked: _likedIds.contains(item.id),
                    isSaved: state.isInMyList(item.id),
                    onPlay: () => _openPlayer(context, item),
                    onLike: () => _toggleLike(item.id),
                    onSave: () => state.toggleMyList(item),
                    onInfo: () => _openDetail(context, item),
                    onShare: () => _shareItem(context, item),
                  );
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 36)),
          ] else ...[
            // Classic Carrousels mode
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: HeroBanner(
                  items: state.featuredItems,
                  onPlay: (item) => _openPlayer(context, item),
                  onInfo: (item) => _openDetail(context, item),
                  onToggleList: state.toggleMyList,
                  isInMyList: state.isInMyList,
                  onTrailer: (item) {
                    final idx = state.featuredItems
                        .indexWhere((m) => m.id == item.id);
                    _openTrailers(
                      context,
                      state.featuredItems,
                      initialIndex: idx < 0 ? 0 : idx,
                    );
                  },
                ),
              ),
            ),

            // Continue watching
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

            // Top 10 Carousel
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: TopTenCarousel(
                  title: 'Top 10 en France aujourd\'hui',
                  items: topTen,
                  onItemTap: (item) => _openDetail(context, item),
                ),
              ),
            ),

            // Ma Liste (when non-empty)
            if (myList.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: MediaCarousel(
                    title: 'Ma Liste',
                    items: myList,
                    onItemTap: (item) => _openDetail(context, item),
                  ),
                ),
              ),

            // Films Tendance
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: MediaCarousel(
                  title: 'Films Tendance',
                  items: movies,
                  onItemTap: (item) => _openDetail(context, item),
                  onSeeAll: widget.onOpenCategory != null
                      ? () => widget.onOpenCategory!(MediaType.movie)
                      : null,
                ),
              ),
            ),

            // Séries Tendance
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: MediaCarousel(
                  title: 'Séries Tendance',
                  items: series,
                  onItemTap: (item) => _openDetail(context, item),
                  onSeeAll: widget.onOpenCategory != null
                      ? () => widget.onOpenCategory!(MediaType.series)
                      : null,
                ),
              ),
            ),

            // Animes Populaires
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: MediaCarousel(
                  title: 'Animes Populaires',
                  items: anime,
                  onItemTap: (item) => _openDetail(context, item),
                  onSeeAll: widget.onOpenCategory != null
                      ? () => widget.onOpenCategory!(MediaType.anime)
                      : null,
                ),
              ),
            ),

            // LiveWatch en direct
            SliverToBoxAdapter(
              key: _liveKey,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                              color: AppTheme.primaryRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'WaveFlix Live en direct',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontSize: 19),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const LiveWatchScreen(),
                                ),
                              );
                            },
                            child: const Text('TV & Radio FM'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 132,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: pad),
                        itemCount: LiveChannels.all.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final channel = LiveChannels.all[index];
                          return _LiveChannelCard(
                            channel: channel,
                            onTap: () =>
                                _showLiveChannelDialog(context, channel),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ViewModePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? Colors.white : AppTheme.divider,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.black : AppTheme.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.black : AppTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickShortcutPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool accent;
  final VoidCallback onTap;

  const _QuickShortcutPill({
    required this.icon,
    required this.label,
    this.accent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent
          ? AppTheme.primaryRed.withValues(alpha: 0.16)
          : AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accent
                  ? AppTheme.primaryRed.withValues(alpha: 0.55)
                  : AppTheme.divider,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: accent ? AppTheme.primaryRed : AppTheme.textPrimary,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveChannelCard extends StatelessWidget {
  final LiveChannel channel;
  final VoidCallback onTap;

  const _LiveChannelCard({
    required this.channel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 224,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: channel.accentColor.withValues(alpha: 0.45),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                channel.accentColor.withValues(alpha: 0.22),
                AppTheme.surface,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryRed,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'DIRECT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    channel.category,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.visibility_rounded,
                    color: AppTheme.textMuted,
                    size: 13,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    channel.formattedViewers,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                channel.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                channel.currentShow,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

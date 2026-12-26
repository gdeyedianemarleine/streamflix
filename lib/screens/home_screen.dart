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
import 'search_screen.dart';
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
      onShare: (selected) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lien de « ${selected.title} » copié pour le partage.'),
          ),
        );
      },
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Consumer<AccountState>(
          builder: (ctx, state, __) => NotificationsScreen(
            notifications:
                state.notifications.map(_mapNotification).toList(),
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

  void _openSearchShortcut(BuildContext context) {
    if (widget.onOpenSearch != null) {
      widget.onOpenSearch!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SearchScreen()),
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
          // Hero Banner + Floating Top Bar
          SliverToBoxAdapter(
            child: Stack(
              children: [
                HeroBanner(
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
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: pad, vertical: 10),
                    child: Row(
                      children: [
                        // Brand logo
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 19,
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
                        // Search shortcut
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.black.withValues(alpha: 0.45),
                            foregroundColor: Colors.white,
                          ),
                          tooltip: 'Rechercher',
                          onPressed: () => _openSearchShortcut(context),
                          icon: const Icon(Icons.search_rounded, size: 21),
                        ),
                        const SizedBox(width: 6),
                        // Notification bell with unread badge
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor:
                                    Colors.black.withValues(alpha: 0.45),
                                foregroundColor: Colors.white,
                              ),
                              tooltip: 'Notifications',
                              onPressed: () => _openNotifications(context),
                              icon: const Icon(
                                Icons.notifications_outlined,
                                size: 21,
                              ),
                            ),
                            if (account.unreadCount > 0)
                              Positioned(
                                right: 4,
                                top: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryRed,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.black,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    account.unreadCount > 9
                                        ? '9+'
                                        : '${account.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        // Active profile avatar
                        GestureDetector(
                          onTap: () => _openProfiles(context),
                          child: Tooltip(
                            message: 'Profil : ${profile.name}',
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Color(profile.avatarColorValue),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  width: 1.4,
                                ),
                              ),
                              child: Icon(
                                UserProfile.iconFromCode(
                                  profile.avatarIconCode,
                                ),
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Kids-mode banner
          if (profile.isKids)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 10, pad, 4),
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

          // Quick pill shortcuts
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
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
                      icon: Icons.bolt_rounded,
                      label: 'Clips rapides',
                      accent: true,
                      onTap: () => _openTrailers(context, state.allMedia),
                    ),
                    const SizedBox(width: 8),
                    _QuickShortcutPill(
                      icon: Icons.live_tv_rounded,
                      label: 'WaveFlix Live',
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
                  ],
                ),
              ),
            ),
          ),

          // Genre chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 20),
              child: CategoryChips(
                genres: state.availableGenres,
                selectedGenre: state.selectedGenre,
                onSelected: state.setGenre,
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

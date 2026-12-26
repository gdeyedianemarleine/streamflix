import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';

class NewAndHotScreen extends StatefulWidget {
  final ValueChanged<MediaItem>? onItemTap;
  final ValueChanged<MediaItem>? onPlayTap;
  final bool Function(String mediaId)? isReminderSet;
  final ValueChanged<MediaItem>? onToggleReminder;

  const NewAndHotScreen({
    super.key,
    this.onItemTap,
    this.onPlayTap,
    this.isReminderSet,
    this.onToggleReminder,
  });

  @override
  State<NewAndHotScreen> createState() => _NewAndHotScreenState();
}

class _NewAndHotScreenState extends State<NewAndHotScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<String> _localReminders = {};

  static const List<String> _upcomingDates = [
    'VEN. 17',
    'DIM. 19',
    'MER. 22',
    'SAM. 25',
    'MAR. 28',
    'VEN. 31',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _hasReminder(String mediaId) {
    if (widget.isReminderSet != null) return widget.isReminderSet!(mediaId);
    return _localReminders.contains(mediaId);
  }

  void _toggleReminder(MediaItem item) {
    if (widget.onToggleReminder != null) {
      widget.onToggleReminder!(item);
      return;
    }
    setState(() {
      if (_localReminders.contains(item.id)) {
        _localReminders.remove(item.id);
      } else {
        _localReminders.add(item.id);
      }
    });
    final active = _localReminders.contains(item.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          active
              ? 'Rappel activé pour « ${item.title} ».'
              : 'Rappel désactivé pour « ${item.title} ».',
        ),
      ),
    );
  }

  void _handleOpen(MediaItem item) {
    widget.onItemTap?.call(item);
  }

  void _handlePlay(MediaItem item) {
    if (widget.onPlayTap != null) {
      widget.onPlayTap!(item);
    } else {
      widget.onItemTap?.call(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final hPad = Responsive.horizontalPadding(context);

    final upcoming = appState.featuredItems.isNotEmpty
        ? appState.featuredItems
        : appState.allMedia.take(6).toList();

    final everyoneWatching = [...appState.allMedia]
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final top10All = everyoneWatching.take(10).toList();

    final topSeriesAndAnime = [...appState.series, ...appState.anime]
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final top10Series = topSeriesAndAnime.take(10).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 10),
              child: Text(
                'Nouveautés',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(4),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: Responsive.isMobile(context),
                  tabAlignment: Responsive.isMobile(context)
                      ? TabAlignment.start
                      : TabAlignment.fill,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  labelColor: Colors.black,
                  unselectedLabelColor: AppTheme.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: const [
                    Tab(text: 'Bientôt disponible'),
                    Tab(text: 'Tout le monde regarde'),
                    Tab(text: 'Top 10 Séries'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _UpcomingList(
                    items: upcoming,
                    dates: _upcomingDates,
                    hPad: hPad,
                    hasReminder: _hasReminder,
                    onToggleReminder: _toggleReminder,
                    onItemTap: _handleOpen,
                  ),
                  _RankedList(
                    items: top10All,
                    badgeLabel: 'POPULAIRE',
                    hPad: hPad,
                    isInMyList: appState.isInMyList,
                    onToggleMyList: appState.toggleMyList,
                    onItemTap: _handleOpen,
                    onPlayTap: _handlePlay,
                  ),
                  _RankedList(
                    items: top10Series,
                    badgeLabel: 'TOP SÉRIE',
                    hPad: hPad,
                    isInMyList: appState.isInMyList,
                    onToggleMyList: appState.toggleMyList,
                    onItemTap: _handleOpen,
                    onPlayTap: _handlePlay,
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

class _UpcomingList extends StatelessWidget {
  final List<MediaItem> items;
  final List<String> dates;
  final double hPad;
  final bool Function(String) hasReminder;
  final ValueChanged<MediaItem> onToggleReminder;
  final ValueChanged<MediaItem> onItemTap;

  const _UpcomingList({
    required this.items,
    required this.dates,
    required this.hPad,
    required this.hasReminder,
    required this.onToggleReminder,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Aucune sortie prévue pour le moment.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 32),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 22),
      itemBuilder: (context, index) {
        final item = items[index];
        final reminded = hasReminder(item.id);
        final dateParts = dates[index % dates.length].split(' ');

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateParts.first,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    dateParts.length > 1 ? dateParts[1] : '',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => onItemTap(item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PreviewImageBanner(
                      imageUrl: item.backdropUrl.isNotEmpty
                          ? item.backdropUrl
                          : item.posterUrl,
                      title: item.title,
                      badgeText: 'BIENTÔT',
                      badgeColor: AppTheme.accentPurple,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            backgroundColor: reminded
                                ? AppTheme.primaryRed.withValues(alpha: 0.18)
                                : AppTheme.surfaceElevated,
                            foregroundColor:
                                reminded ? AppTheme.primaryRed : Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => onToggleReminder(item),
                          icon: Icon(
                            reminded
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_none_rounded,
                            size: 18,
                          ),
                          label: Text(
                            reminded ? 'Rappel actif' : 'Me rappeler',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.synopsis,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.genres.take(3).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RankedList extends StatelessWidget {
  final List<MediaItem> items;
  final String badgeLabel;
  final double hPad;
  final bool Function(String) isInMyList;
  final ValueChanged<MediaItem> onToggleMyList;
  final ValueChanged<MediaItem> onItemTap;
  final ValueChanged<MediaItem> onPlayTap;

  const _RankedList({
    required this.items,
    required this.badgeLabel,
    required this.hPad,
    required this.isInMyList,
    required this.onToggleMyList,
    required this.onItemTap,
    required this.onPlayTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Aucun classement disponible.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 32),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 22),
      itemBuilder: (context, index) {
        final item = items[index];
        final rank = index + 1;
        final inList = isInMyList(item.id);

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onItemTap(item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PreviewImageBanner(
                  imageUrl: item.backdropUrl.isNotEmpty
                      ? item.backdropUrl
                      : item.posterUrl,
                  title: item.title,
                  badgeText: '#$rank • $badgeLabel',
                  badgeColor: AppTheme.primaryRed,
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: rank <= 3
                                  ? AppTheme.primaryRed
                                  : AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$rank',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppTheme.gold,
                                size: 16,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                item.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.synopsis,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => onPlayTap(item),
                              icon: const Icon(Icons.play_arrow_rounded, size: 20),
                              label: const Text(
                                'Regarder',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: AppTheme.divider),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => onToggleMyList(item),
                            icon: Icon(
                              inList ? Icons.check_rounded : Icons.add_rounded,
                              size: 18,
                            ),
                            label: Text(
                              inList ? 'Ajouté' : 'Ma Liste',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _PreviewImageBanner extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String badgeText;
  final Color badgeColor;

  const _PreviewImageBanner({
    required this.imageUrl,
    required this.title,
    required this.badgeText,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: AppTheme.surfaceElevated),
                errorWidget: (_, __, ___) => _FallbackBanner(title: title),
              )
            else
              _FallbackBanner(title: title),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x22000000),
                    Colors.transparent,
                    Color(0x88000000),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  final String title;

  const _FallbackBanner({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2D1928), AppTheme.surfaceElevated],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/download_item.dart';
import '../models/media_item.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../providers/audio_state.dart';
import '../providers/theme_state.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/vybe_components.dart';
import 'audio_screen.dart';
import 'cast_screen.dart';
import 'catalog_screen.dart';
import 'creator_studio_screen.dart';
import 'detail_screen.dart';
import 'downloads_screen.dart';
import 'home_screen.dart';
import 'live_watch_screen.dart';
import 'my_netflix_screen.dart';
import 'player_screen.dart';
import 'search_screen.dart';
import 'subscription_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  bool _miniPlayerDismissed = false;
  bool _miniPlaying = true;

  void _openCategory(MediaType type) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatalogScreen(initialType: type),
      ),
    );
  }

  void _openDetail(MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailScreen(item: item),
      ),
    );
  }

  void _openPlayer(MediaItem item) {
    context.read<AppState>().markAsWatching(item, progress: 0.35);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(item: item),
      ),
    );
  }

  void _openDownloadedItem(DownloadItem dlItem) {
    final all = context.read<AppState>().allMedia;
    for (final media in all) {
      if (media.id == dlItem.mediaId) {
        if (dlItem.hasLocalFile) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PlayerScreen(
                item: media,
                localFilePath: dlItem.localFilePath,
              ),
            ),
          );
          return;
        }
        _openDetail(media);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('« ${dlItem.title} » est prêt pour la lecture hors ligne.'),
      ),
    );
  }

  Widget? _buildActiveMiniBar(
    BuildContext context,
    AppState appState,
    AudioState audioState,
  ) {
    // 1. Background Audio Player takes priority if an audio track is active
    final activeAudio = audioState.currentTrack;
    if (activeAudio != null) {
      return MiniPlayerBar(
        title: activeAudio.title,
        subtitle: 'Audio • ${activeAudio.artist}',
        progress: audioState.progress,
        isPlaying: audioState.isPlaying,
        onTap: () => AudioScreen.showNowPlayingSheet(context),
        onPlayPause: audioState.togglePlayPause,
        onCast: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CastScreen(mediaTitle: activeAudio.title),
            ),
          );
        },
        onClose: audioState.stop,
      );
    }

    // 2. Otherwise show Video Resume Mini-Player Bar
    final resumeList = appState.continueWatching;
    if (!_miniPlayerDismissed && resumeList.isNotEmpty) {
      final activeVideo = resumeList.first;
      return MiniPlayerBar(
        title: activeVideo.title,
        subtitle: 'Reprendre • ${activeVideo.duration}',
        progress: activeVideo.watchProgress,
        isPlaying: _miniPlaying,
        onTap: () => _openPlayer(activeVideo),
        onPlayPause: () => setState(() => _miniPlaying = !_miniPlaying),
        onCast: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CastScreen(mediaTitle: activeVideo.title),
            ),
          );
        },
        onClose: () => setState(() => _miniPlayerDismissed = true),
      );
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = Responsive.isDesktop(context);
    final isTablet = Responsive.isTablet(context);
    final appState = context.watch<AppState>();
    final audioState = context.watch<AudioState>();
    final themeState = context.watch<ThemeState>();
    final account = context.watch<AccountState>();

    final pages = [
      HomeScreen(
        onOpenCategory: _openCategory,
        onOpenSearch: () => setState(() => _selectedIndex = 1),
      ),
      const SearchScreen(),
      const AudioScreen(),
      const LiveWatchScreen(),
      MyNetflixScreen(
        onOpenDownloads: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DownloadsScreen(
                onDiscoverTap: () => Navigator.pop(context),
                onItemTap: _openDownloadedItem,
              ),
            ),
          );
        },
      ),
    ];

    final activeMini = _buildActiveMiniBar(context, appState, audioState);

    // Desktop / Smart TV Experience: Full VYBE Sidebar with Logo, Theme Toggle & Promo Card
    if (isDesktop) {
      final isDark = themeState.isDark;
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 244,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF110E1F) : Colors.white,
                border: Border(
                  right: BorderSide(
                    color: isDark ? AppTheme.divider : AppTheme.lightDivider,
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 18, 16, 18),
                      child: VybeLogo(iconSize: 28, fontSize: 20),
                    ),
                    _SidebarNavItem(
                      icon: Icons.home_rounded,
                      label: 'Accueil',
                      selected: _selectedIndex == 0,
                      onTap: () => setState(() => _selectedIndex = 0),
                    ),
                    _SidebarNavItem(
                      icon: Icons.explore_rounded,
                      label: 'Explorer',
                      selected: _selectedIndex == 1,
                      onTap: () => setState(() => _selectedIndex = 1),
                    ),
                    _SidebarNavItem(
                      icon: Icons.headphones_rounded,
                      label: 'Audio & Podcasts',
                      selected: _selectedIndex == 2,
                      onTap: () => setState(() => _selectedIndex = 2),
                    ),
                    _SidebarNavItem(
                      icon: Icons.live_tv_rounded,
                      label: 'En Direct',
                      selected: _selectedIndex == 3,
                      onTap: () => setState(() => _selectedIndex = 3),
                    ),
                    _SidebarNavItem(
                      icon: Icons.person_rounded,
                      label: 'Mon Compte',
                      selected: _selectedIndex == 4,
                      onTap: () => setState(() => _selectedIndex = 4),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: Divider(),
                    ),
                    _SidebarNavItem(
                      icon: Icons.video_call_rounded,
                      label: 'Studio Créateur',
                      selected: false,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CreatorStudioScreen(),
                        ),
                      ),
                    ),
                    _SidebarNavItem(
                      icon: isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      label: isDark ? 'Mode Clair' : 'Mode Sombre',
                      selected: false,
                      onTap: themeState.toggleTheme,
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: VybeSidebarPromoCard(
                        planName: account.currentPlan.name,
                        onSubscribe: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SubscriptionScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: pages,
                    ),
                  ),
                  if (activeMini != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: activeMini,
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Tablet Experience: Compact NavigationRail
    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 12),
                child: IconButton(
                  tooltip: themeState.isDark ? 'Mode Clair' : 'Mode Sombre',
                  onPressed: themeState.toggleTheme,
                  icon: Icon(
                    themeState.isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: Text('Accueil'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore_rounded),
                  label: Text('Explorer'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.headphones_outlined),
                  selectedIcon: Icon(Icons.headphones_rounded),
                  label: Text('Audio'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.live_tv_outlined),
                  selectedIcon: Icon(Icons.live_tv_rounded),
                  label: Text('En Direct'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: Text('Profil'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: pages,
                    ),
                  ),
                  if (activeMini != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: activeMini,
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile Experience: VYBE Bottom NavigationBar + Floating Mini-Player
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          if (activeMini != null)
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: activeMini,
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explorer',
          ),
          NavigationDestination(
            icon: Icon(Icons.headphones_outlined),
            selectedIcon: Icon(Icons.headphones_rounded),
            label: 'Audio',
          ),
          NavigationDestination(
            icon: Icon(Icons.live_tv_outlined),
            selectedIcon: Icon(Icons.live_tv_rounded),
            label: 'En Direct',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: selected ? AppTheme.primaryGradient : null,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? Colors.white
                      : (isDark
                          ? AppTheme.textSecondary
                          : AppTheme.lightTextSecondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : (isDark
                              ? AppTheme.textPrimary
                              : AppTheme.lightTextPrimary),
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

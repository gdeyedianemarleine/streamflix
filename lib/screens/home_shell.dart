import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/utils/responsive.dart';
import '../models/download_item.dart';
import '../models/media_item.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../widgets/mini_player_bar.dart';
import 'cast_screen.dart';
import 'catalog_screen.dart';
import 'detail_screen.dart';
import 'downloads_screen.dart';
import 'home_screen.dart';
import 'my_netflix_screen.dart';
import 'new_and_hot_screen.dart';
import 'player_screen.dart';
import 'search_screen.dart';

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
        _openDetail(media);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('« ${dlItem.title} » est prêt pour la lecture hors ligne.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = !Responsive.isMobile(context);
    final account = context.watch<AccountState>();
    final appState = context.watch<AppState>();
    final resumeList = appState.continueWatching;
    final activeMini =
        (!_miniPlayerDismissed && resumeList.isNotEmpty) ? resumeList.first : null;

    final pages = [
      HomeScreen(
        onOpenCategory: _openCategory,
        onOpenSearch: () => setState(() => _selectedIndex = 2),
      ),
      NewAndHotScreen(
        onItemTap: _openDetail,
        onPlayTap: _openPlayer,
        isReminderSet: account.isReminderSet,
        onToggleReminder: (item) => account.toggleReminder(item.id),
      ),
      const SearchScreen(),
      DownloadsScreen(
        onDiscoverTap: () => setState(() => _selectedIndex = 0),
        onItemTap: _openDownloadedItem,
      ),
      MyNetflixScreen(
        onOpenDownloads: () => setState(() => _selectedIndex = 3),
      ),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: Text('Accueil'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.local_fire_department_outlined),
                  selectedIcon: Icon(Icons.local_fire_department_rounded),
                  label: Text('Nouveautés'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.search_outlined),
                  selectedIcon: Icon(Icons.search_rounded),
                  label: Text('Recherche'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.download_outlined),
                  selectedIcon: Icon(Icons.download_rounded),
                  label: Text('Télécharg.'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: Text('Mon Netflix'),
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
                      child: MiniPlayerBar(
                        title: activeMini.title,
                        subtitle: 'Reprendre • ${activeMini.duration}',
                        progress: activeMini.watchProgress,
                        isPlaying: _miniPlaying,
                        onTap: () => _openPlayer(activeMini),
                        onPlayPause: () =>
                            setState(() => _miniPlaying = !_miniPlaying),
                        onCast: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CastScreen(mediaTitle: activeMini.title),
                            ),
                          );
                        },
                        onClose: () =>
                            setState(() => _miniPlayerDismissed = true),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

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
              child: MiniPlayerBar(
                title: activeMini.title,
                subtitle: 'Reprendre • ${activeMini.duration}',
                progress: activeMini.watchProgress,
                isPlaying: _miniPlaying,
                onTap: () => _openPlayer(activeMini),
                onPlayPause: () =>
                    setState(() => _miniPlaying = !_miniPlaying),
                onCast: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CastScreen(mediaTitle: activeMini.title),
                    ),
                  );
                },
                onClose: () => setState(() => _miniPlayerDismissed = true),
              ),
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
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department_rounded),
            label: 'Nouveautés',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search_rounded),
            label: 'Recherche',
          ),
          NavigationDestination(
            icon: Icon(Icons.download_outlined),
            selectedIcon: Icon(Icons.download_rounded),
            label: 'Télécharg.',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Mon Netflix',
          ),
        ],
      ),
    );
  }
}

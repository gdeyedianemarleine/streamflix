import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../models/notification_item.dart';
import '../models/user_profile.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../providers/downloads_state.dart';
import '../widgets/continue_watching_row.dart';
import '../widgets/media_carousel.dart';
import 'account_screen.dart';
import 'actors_screen.dart';
import 'auth_screen.dart';
import 'calendar_screen.dart';
import 'cast_screen.dart';
import 'categories_screen.dart';
import 'collections_screen.dart';
import 'detail_screen.dart';
import 'devices_screen.dart';
import 'downloads_screen.dart';
import 'games_screen.dart';
import 'help_center_screen.dart';
import 'live_watch_screen.dart';
import 'my_list_screen.dart';
import 'network_settings_screen.dart';
import 'notifications_screen.dart';
import 'player_screen.dart';
import 'profiles_screen.dart';
import 'stats_screen.dart';
import 'subscription_screen.dart';
import 'watch_party_screen.dart';

class MyNetflixScreen extends StatelessWidget {
  final VoidCallback? onOpenDownloads;

  const MyNetflixScreen({super.key, this.onOpenDownloads});

  void _showExploreSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.filter_list_rounded, color: AppTheme.primaryRed),
                title: const Text('Parcourir & Filtres'),
                subtitle: const Text('Par genre, langue (VF/VOSTFR) et note'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.collections_bookmark_rounded, color: AppTheme.accentPurple),
                title: const Text('Collections & Sagas'),
                subtitle: const Text('Marvel, Dune, Harry Potter, Shonen...'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CollectionsScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_search_rounded, color: AppTheme.gold),
                title: const Text('Acteurs Tendance'),
                subtitle: const Text('Découvrir les castings et filmographies'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ActorsScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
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

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Consumer<AccountState>(
          builder: (_, state, __) => NotificationsScreen(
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

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = context.watch<AccountState>();
    final downloads = context.watch<DownloadsState>();
    final profile = account.activeProfile;
    final plan = account.currentPlan;
    final hPad = Responsive.horizontalPadding(context);

    final myList = appState.myList;
    final continueItems = appState.continueWatching;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Text('Mon Netflix'),
        actions: [
          IconButton(
            tooltip: 'Compte & Paramètres',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AccountScreen(),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Profile header
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 12),
              child: Column(
                children: [
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      color: Color(profile.avatarColorValue),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Color(profile.avatarColorValue)
                              .withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      UserProfile.iconFromCode(profile.avatarIconCode),
                      color: Colors.white,
                      size: 46,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        profile.name,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (profile.isKids) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.success,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            'ENFANTS',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ProfilesScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: const Text('Changer de profil'),
                  ),
                  const SizedBox(height: 10),
                  // Active subscription badge
                  Material(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SubscriptionScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.primaryRed.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.primaryRed.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.workspace_premium_rounded,
                                color: AppTheme.primaryRed,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Abonnement ${plan.name}',
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${plan.name} • ${account.subscriptionStatus}',
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppTheme.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Quick hub tiles
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
              child: Column(
                children: [
                  _HubTile(
                    icon: Icons.notifications_rounded,
                    iconBg: AppTheme.primaryRed,
                    title: 'Notifications',
                    subtitle: account.unreadCount > 0
                        ? '${account.unreadCount} non lue(s)'
                        : 'Tout est lu',
                    badgeCount: account.unreadCount,
                    onTap: () => _openNotifications(context),
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.download_rounded,
                    iconBg: const Color(0xFF2563EB),
                    title: 'Téléchargements',
                    subtitle: downloads.items.isEmpty
                        ? 'Aucun titre téléchargé'
                        : '${downloads.items.length} titre(s) sur cet appareil',
                    onTap: () {
                      if (onOpenDownloads != null) {
                        onOpenDownloads!();
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DownloadsScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.bookmark_rounded,
                    iconBg: AppTheme.accentPurple,
                    title: 'Ma Liste',
                    subtitle: myList.isEmpty
                        ? 'Ajoutez vos titres favoris'
                        : '${myList.length} titre(s) sauvegardé(s)',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MyListScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.bar_chart_rounded,
                    iconBg: const Color(0xFFF97316),
                    title: 'Statistiques & XP',
                    subtitle: 'Niveau WaveFlix, genres favoris & badges',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const StatsScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.manage_accounts_rounded,
                    iconBg: const Color(0xFF10B981),
                    title: 'Compte & Paramètres',
                    subtitle: account.isSignedIn && account.userEmail.isNotEmpty
                        ? account.userEmail
                        : 'Préférences, sécurité & facturation',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AccountScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.cast_rounded,
                    iconBg: const Color(0xFFDC2626),
                    title: 'Partager mon écran & Cast',
                    subtitle: 'Diffuser et synchroniser sur plusieurs appareils',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CastScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.speed_rounded,
                    iconBg: const Color(0xFF0D9488),
                    title: 'Streaming & Réseau',
                    subtitle: 'Buffering adaptatif, Wi-Fi HD & cache vidéo',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NetworkSettingsScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.groups_rounded,
                    iconBg: const Color(0xFFE11D48),
                    title: 'Watch Party',
                    subtitle: 'Regarder ensemble avec chat en direct',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const WatchPartyScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.live_tv_rounded,
                    iconBg: const Color(0xFFF59E0B),
                    title: 'WaveFlix Live TV & Radio FM',
                    subtitle: 'Chaînes en direct, guide EPG & stations FM',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LiveWatchScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.calendar_month_rounded,
                    iconBg: const Color(0xFF0EA5E9),
                    title: 'Calendrier des sorties',
                    subtitle: 'Films, séries et animes de la semaine',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CalendarScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.sports_esports_rounded,
                    iconBg: const Color(0xFF9333EA),
                    title: 'Jeux & Rétrogaming',
                    subtitle: 'Catalogue mobile & classiques rétro',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const GamesScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.explore_rounded,
                    iconBg: const Color(0xFF14B8A6),
                    title: 'Explorer : Genres, Acteurs & Sagas',
                    subtitle: 'Parcourir par langue, collection ou casting',
                    onTap: () => _showExploreSheet(context),
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.devices_rounded,
                    iconBg: const Color(0xFF64748B),
                    title: 'Appareils & Sécurité',
                    subtitle: 'Appareils connectés, historique & transfert',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DevicesScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _HubTile(
                    icon: Icons.help_outline_rounded,
                    iconBg: const Color(0xFF475569),
                    title: 'Centre d\'aide & Support',
                    subtitle: 'FAQ, DNS & VPN, DMCA, écrire au staff',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const HelpCenterScreen(),
                        ),
                      );
                    },
                  ),
                  if (!account.isSignedIn) ...[
                    const SizedBox(height: 10),
                    _HubTile(
                      icon: Icons.login_rounded,
                      iconBg: AppTheme.primaryRed,
                      title: 'Connexion / Inscription',
                      subtitle: 'Synchroniser vos profils et abonnements',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AuthScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Preview row: Ma Liste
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

          // Preview row: Continuer à regarder
          if (continueItems.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: ContinueWatchingRow(
                  items: continueItems,
                  onPlay: (item) => _openPlayer(context, item),
                  onRemove: (item) => appState.removeFromHistory(item.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  const _HubTile({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.divider),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (badgeCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

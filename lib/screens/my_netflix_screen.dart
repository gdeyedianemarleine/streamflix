import 'package:cached_network_image/cached_network_image.dart';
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
import '../providers/locale_state.dart';
import '../providers/theme_state.dart';
import 'account_screen.dart';
import 'actors_screen.dart';
import 'admin_screen.dart';
import 'audio_screen.dart';
import 'auth_screen.dart';
import 'auth_security_screen.dart';
import 'calendar_screen.dart';
import 'cast_screen.dart';
import 'categories_screen.dart';
import 'collections_screen.dart';
import 'creator_studio_screen.dart';
import 'detail_screen.dart';
import 'devices_screen.dart';
import 'downloads_screen.dart';
import 'games_screen.dart';
import 'help_center_screen.dart';
import 'live_watch_screen.dart';
import 'moderation_screen.dart';
import 'my_list_screen.dart';
import 'network_settings_screen.dart';
import 'notifications_screen.dart';
import 'player_screen.dart';
import 'profiles_screen.dart';
import 'rentals_screen.dart';
import 'stats_screen.dart';
import 'subscription_screen.dart';
import 'watch_party_screen.dart';

class MyNetflixScreen extends StatefulWidget {
  final VoidCallback? onOpenDownloads;

  const MyNetflixScreen({super.key, this.onOpenDownloads});

  @override
  State<MyNetflixScreen> createState() => _MyNetflixScreenState();
}

class _MyNetflixScreenState extends State<MyNetflixScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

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

  void _showExploreSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.filter_list_rounded,
                    color: AppTheme.primaryRed),
                title: const Text('Parcourir & Filtres'),
                subtitle:
                    const Text('Par année, genre et langue (VF/VOSTFR)'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const CategoriesScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.collections_bookmark_rounded,
                    color: AppTheme.accentPurple),
                title: const Text('Collections & Sagas'),
                subtitle:
                    const Text('Marvel, Dune, Harry Potter, Shonen...'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const CollectionsScreen()),
                  );
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.person_search_rounded, color: AppTheme.gold),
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

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = context.watch<AccountState>();
    final downloads = context.watch<DownloadsState>();
    final themeState = context.watch<ThemeState>();
    final localeState = context.watch<LocaleState>();
    final profile = account.activeProfile;
    final plan = account.currentPlan;
    final hPad = Responsive.horizontalPadding(context);

    final myList = appState.myList;
    final continueItems = appState.continueWatching;
    final xp = (continueItems.length * 120) +
        (myList.length * 60) +
        (account.ratings.length * 40);
    final level = (xp ~/ 300) + 1;

    final highlights = <_HighlightItem>[
      _HighlightItem(
        icon: Icons.notifications_rounded,
        label: 'Alertes',
        badge: account.unreadCount > 0 ? '${account.unreadCount}' : null,
        onTap: () => _openNotifications(context),
      ),
      _HighlightItem(
        icon: Icons.download_rounded,
        label: 'Hors-ligne',
        badge: downloads.items.isNotEmpty ? '${downloads.items.length}' : null,
        onTap: () {
          if (widget.onOpenDownloads != null) {
            widget.onOpenDownloads!();
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const DownloadsScreen()),
          );
        },
      ),
      _HighlightItem(
        icon: Icons.cast_rounded,
        label: 'Cast',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CastScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.groups_rounded,
        label: 'Party',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const WatchPartyScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.live_tv_rounded,
        label: 'Live',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LiveWatchScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.auto_graph_rounded,
        label: 'Stats XP',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StatsScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.calendar_month_rounded,
        label: 'Agenda',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CalendarScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.sports_esports_rounded,
        label: 'Jeux',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const GamesScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.video_call_rounded,
        label: 'Studio',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreatorStudioScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.headphones_rounded,
        label: 'Audio',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AudioScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.shopping_bag_rounded,
        label: 'VOD',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RentalsScreen()),
        ),
      ),
      _HighlightItem(
        icon: Icons.explore_rounded,
        label: 'Explorer',
        onTap: () => _showExploreSheet(context),
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Row(
          children: [
            Flexible(
              child: Text(
                profile.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.verified_rounded,
              color: Color(0xFF3897F0),
              size: 18,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Changer de profil',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfilesScreen()),
            ),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            tooltip: 'Compte & Paramètres',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AccountScreen()),
            ),
            icon: const Icon(Icons.menu_rounded),
          ),
        ],
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Instagram Profile Header Row: Avatar + 3 KPI stats
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ProfilesScreen()),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppTheme.storyGradient,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.background,
                            ),
                            child: CircleAvatar(
                              radius: 36,
                              backgroundColor: Color(profile.avatarColorValue),
                              child: Icon(
                                UserProfile.iconFromCode(
                                    profile.avatarIconCode),
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _StatCol(value: '${myList.length}', label: 'Ma Liste'),
                            _StatCol(
                                value: '${continueItems.length}',
                                label: 'En cours'),
                            _StatCol(value: 'Niv. $level', label: '$xp XP'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Bio / Plan status
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${plan.name} • ${account.subscriptionStatus}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (account.isSuperAdmin) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.gold,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'SUPER ADMIN',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                      if (profile.isKids) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.success,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'ENFANTS',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    account.isSignedIn && account.userEmail.isNotEmpty
                        ? account.userEmail
                        : 'Streaming WaveFlix illimité • Sans publicité',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Side-by-side Instagram action pills
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.surfaceElevated,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const ProfilesScreen()),
                          ),
                          child: const Text(
                            'Modifier profil',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.surfaceElevated,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const SubscriptionScreen()),
                          ),
                          child: const Text(
                            'Abonnement',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.surfaceElevated,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        tooltip: 'Partager mon écran',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const CastScreen()),
                        ),
                        icon: const Icon(Icons.cast_rounded, size: 19),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Instagram Story Highlights strip
          SliverToBoxAdapter(
            child: SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
                itemCount: highlights.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, i) => _HighlightBubble(item: highlights[i]),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabHeaderDelegate(
              TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                indicatorWeight: 1.5,
                labelColor: Colors.white,
                unselectedLabelColor: AppTheme.textMuted,
                tabs: const [
                  Tab(icon: Icon(Icons.grid_on_rounded)),
                  Tab(icon: Icon(Icons.play_circle_outline_rounded)),
                  Tab(icon: Icon(Icons.tune_rounded)),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _ProfileMediaGrid(
              items: myList,
              emptyText: 'Enregistrez des films et séries dans Ma Liste.',
              onTap: (item) => _openDetail(context, item),
            ),
            _ProfileMediaGrid(
              items: continueItems,
              emptyText: 'Vos lectures récentes apparaîtront ici.',
              onTap: (item) => _openPlayer(context, item),
            ),
            ListView(
              padding: EdgeInsets.all(hPad),
              children: [
                if (account.isSuperAdmin) ...[
                  _SettingsRow(
                    icon: Icons.admin_panel_settings_rounded,
                    title: 'Panneau Super Admin',
                    subtitle: 'Statistiques, catalogue, routes & GeniusPay',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AdminScreen()),
                    ),
                  ),
                  _SettingsRow(
                    icon: Icons.gavel_rounded,
                    title: 'Modération, Licences & Audit',
                    subtitle: 'Signalements, partenaires & journal d\'audit',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ModerationScreen(),
                      ),
                    ),
                  ),
                ],
                _SettingsRow(
                  icon: Icons.shopping_bag_rounded,
                  title: 'Locations & Achats VOD',
                  subtitle: 'Locations 48h, achats & Mobile Money',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RentalsScreen()),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.verified_user_rounded,
                  title: 'Sécurité, 2FA & Confidentialité',
                  subtitle: 'Double authentification, consentements IA & RGPD',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AuthSecurityScreen(),
                    ),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.language_rounded,
                  title: 'Langue : ${localeState.isFrench ? 'Français (FR)' : 'English (EN)'}',
                  subtitle: 'Changer la langue de l\'interface',
                  onTap: localeState.toggleLanguage,
                ),
                _SettingsRow(
                  icon: themeState.isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  title: themeState.isDark ? 'Passer en mode clair' : 'Passer en mode sombre',
                  subtitle: 'Basculer l\'apparence VYBE Dark / Light',
                  onTap: themeState.toggleTheme,
                ),
                _SettingsRow(
                  icon: Icons.video_call_rounded,
                  title: 'Studio Créateur',
                  subtitle: 'Importer, encoder, publier & gérer les droits',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const CreatorStudioScreen()),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.speed_rounded,
                  title: 'Streaming & Réseau',
                  subtitle: 'Buffering adaptatif, Wi-Fi HD & cache',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const NetworkSettingsScreen()),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.devices_rounded,
                  title: 'Appareils & Sécurité',
                  subtitle: 'Sessions actives & transfert de profil',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DevicesScreen()),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.bookmark_rounded,
                  title: 'Gérer Ma Liste',
                  subtitle: '${myList.length} titre(s) sauvegardé(s)',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyListScreen()),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Centre d\'aide & Support',
                  subtitle: 'FAQ, DNS & VPN, écrire au staff',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const HelpCenterScreen()),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.manage_accounts_rounded,
                  title: 'Compte & Paramètres',
                  subtitle: 'Préférences, facturation & parental',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccountScreen()),
                  ),
                ),
                if (!account.isSignedIn)
                  _SettingsRow(
                    icon: Icons.login_rounded,
                    title: 'Connexion / Inscription',
                    subtitle: 'Synchroniser vos profils et abonnements',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String value;
  final String label;

  const _StatCol({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _HighlightItem {
  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;

  const _HighlightItem({
    required this.icon,
    required this.label,
    this.badge,
    required this.onTap,
  });
}

class _HighlightBubble extends StatelessWidget {
  final _HighlightItem item;

  const _HighlightBubble({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.surface,
                    border: Border.all(color: AppTheme.divider, width: 1.5),
                  ),
                  child: Icon(item.icon, color: Colors.white, size: 24),
                ),
                if (item.badge != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.background, width: 1.5),
                      ),
                      child: Text(
                        item.badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMediaGrid extends StatelessWidget {
  final List<MediaItem> items;
  final String emptyText;
  final ValueChanged<MediaItem> onTap;

  const _ProfileMediaGrid({
    required this.items,
    required this.emptyText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 14),
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.only(top: 2, bottom: 28),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1 / 1.25,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        return GestureDetector(
          onTap: () => onTap(item),
          child: CachedNetworkImage(
            imageUrl: item.posterUrl,
            fit: BoxFit.cover,
            memCacheWidth: 420,
            placeholder: (_, __) => Container(color: AppTheme.surface),
            errorWidget: (_, __, ___) => Container(
              color: AppTheme.surfaceElevated,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(8),
              child: Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
      onTap: onTap,
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  const _TabHeaderDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: AppTheme.background,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) => false;
}

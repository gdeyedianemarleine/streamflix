import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

class AppNotificationItem {
  final String id;
  final String title;
  final String message;
  final String timeLabel;
  final String category;
  final IconData icon;
  final Color accentColor;
  final bool isRead;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.category,
    this.icon = Icons.notifications_rounded,
    this.accentColor = AppTheme.primaryRed,
    this.isRead = false,
  });

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      message: message,
      timeLabel: timeLabel,
      category: category,
      icon: icon,
      accentColor: accentColor,
      isRead: isRead ?? this.isRead,
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  final List<AppNotificationItem>? notifications;
  final ValueChanged<String>? onMarkAsRead;
  final VoidCallback? onMarkAllRead;
  final ValueChanged<AppNotificationItem>? onNotificationTap;

  const NotificationsScreen({
    super.key,
    this.notifications,
    this.onMarkAsRead,
    this.onMarkAllRead,
    this.onNotificationTap,
  });

  static const List<AppNotificationItem> defaultNotifications = [
    AppNotificationItem(
      id: 'notif-1',
      title: 'Nouvel épisode disponible',
      message: 'La saison 2 continue : regardez l\'épisode inédit dès maintenant en HD.',
      timeLabel: 'Il y a 18 min',
      category: 'Série',
      icon: Icons.live_tv_rounded,
      accentColor: AppTheme.primaryRed,
      isRead: false,
    ),
    AppNotificationItem(
      id: 'notif-2',
      title: 'Sortie film du week-end',
      message: 'Le thriller événement ajouté au catalogue WaveWatch est disponible en VF et VOSTFR.',
      timeLabel: 'Il y a 2 h',
      category: 'Film',
      icon: Icons.movie_creation_rounded,
      accentColor: AppTheme.accentPurple,
      isRead: false,
    ),
    AppNotificationItem(
      id: 'notif-3',
      title: 'Rappel de sortie',
      message: 'Le titre que vous aviez ajouté à vos rappels arrive très bientôt sur WaveFlix.',
      timeLabel: 'Hier',
      category: 'Rappel',
      icon: Icons.notifications_active_rounded,
      accentColor: AppTheme.gold,
      isRead: false,
    ),
    AppNotificationItem(
      id: 'notif-4',
      title: 'Soirée Anime en direct',
      message: 'Rejoignez la chaîne Anime Non-Stop ce soir à 21h pour un marathon spécial.',
      timeLabel: 'Il y a 2 j',
      category: 'Événement',
      icon: Icons.celebration_rounded,
      accentColor: Color(0xFFF97316),
      isRead: true,
    ),
    AppNotificationItem(
      id: 'notif-5',
      title: 'Nouveau Top 10 de la semaine',
      message: 'Découvrez les films et séries les plus regardés par la communauté WaveFlix.',
      timeLabel: 'Il y a 4 j',
      category: 'Classement',
      icon: Icons.trending_up_rounded,
      accentColor: AppTheme.success,
      isRead: true,
    ),
  ];

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<AppNotificationItem> _localItems;

  @override
  void initState() {
    super.initState();
    _localItems = List<AppNotificationItem>.from(
      widget.notifications ?? NotificationsScreen.defaultNotifications,
    );
  }

  List<AppNotificationItem> get _effectiveItems =>
      widget.notifications ?? _localItems;

  int get _unreadCount => _effectiveItems.where((n) => !n.isRead).length;

  void _markRead(AppNotificationItem item) {
    if (widget.onMarkAsRead != null) {
      widget.onMarkAsRead!(item.id);
    } else if (widget.notifications == null) {
      setState(() {
        final idx = _localItems.indexWhere((n) => n.id == item.id);
        if (idx != -1) {
          _localItems[idx] = _localItems[idx].copyWith(isRead: true);
        }
      });
    }
    widget.onNotificationTap?.call(item);
  }

  void _markAllRead() {
    if (widget.onMarkAllRead != null) {
      widget.onMarkAllRead!();
    } else if (widget.notifications == null) {
      setState(() {
        _localItems =
            _localItems.map((n) => n.copyWith(isRead: true)).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _effectiveItems;
    final hPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Row(
          children: [
            const Text('Notifications'),
            if (_unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text(
                'Tout marquer comme lu',
                style: TextStyle(
                  color: AppTheme.primaryRed,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: items.isEmpty
          ? const _EmptyNotifications()
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 32),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return _NotificationCard(
                  item: item,
                  onTap: () => _markRead(item),
                );
              },
            ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotificationItem item;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !item.isRead;

    return Material(
      color: unread ? AppTheme.surfaceElevated : AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unread
                  ? item.accentColor.withValues(alpha: 0.45)
                  : AppTheme.divider,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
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
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            item.category.toUpperCase(),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.timeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.message,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              color: AppTheme.textMuted,
              size: 56,
            ),
            SizedBox(height: 14),
            Text(
              'Aucune notification',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Vous serez averti ici des nouveaux épisodes, sorties films et rappels.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

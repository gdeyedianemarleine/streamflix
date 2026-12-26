import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../models/user_profile.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static const int _xpPerLevel = 250;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = context.watch<AccountState>();
    final profile = account.activeProfile;
    final plan = account.currentPlan;
    final hPad = Responsive.horizontalPadding(context);

    final continueWatching = appState.continueWatching;
    final myList = appState.myList;
    final allMedia = appState.allMedia;
    final ratingsCount = account.ratings.length;

    // XP & Level calculation
    final totalXp = (continueWatching.length * 120) +
        (myList.length * 40) +
        (ratingsCount * 35);
    final level = (totalXp ~/ _xpPerLevel) + 1;
    final xpInLevel = totalXp % _xpPerLevel;
    final xpProgress = (xpInLevel / _xpPerLevel).clamp(0.0, 1.0);
    final rankLabel = _rankForLevel(level);

    // Estimated hours watched
    final estimatedHours = _estimateWatchHours(continueWatching);
    final streakDays = continueWatching.isEmpty
        ? 0
        : (continueWatching.length * 2 + (ratingsCount > 0 ? 1 : 0))
            .clamp(1, 30);

    // Genre breakdown
    final activityItems = <MediaItem>[
      ...continueWatching,
      ...myList.where((m) => !continueWatching.any((c) => c.id == m.id)),
    ];
    final usingCatalogFallback = activityItems.isEmpty;
    final genreSource = usingCatalogFallback ? allMedia : activityItems;
    final genreCounts = <String, int>{};
    for (final item in genreSource) {
      for (final genre in item.genres) {
        genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
      }
    }
    final sortedGenres = genreCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topGenres = sortedGenres.take(5).toList();
    final totalGenreTags =
        topGenres.fold<int>(0, (sum, entry) => sum + entry.value);

    // Badges
    final badges = _buildBadges(
      continueWatching: continueWatching,
      myList: myList,
      ratingsCount: ratingsCount,
      totalXp: totalXp,
      isSignedIn: account.isSignedIn,
    );
    final unlockedCount = badges.where((b) => b.unlocked).length;

    final isWide = !Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Text('Statistiques & XP'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // WaveWatch-style Level & XP Progress Card
                _XpHeroCard(
                  profile: profile,
                  planName: plan.name,
                  level: level,
                  rankLabel: rankLabel,
                  totalXp: totalXp,
                  xpInLevel: xpInLevel,
                  xpPerLevel: _xpPerLevel,
                  xpProgress: xpProgress,
                ),
                const SizedBox(height: 20),

                // Responsive KPI Grid
                Text(
                  'Aperçu de votre activité',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 18,
                      ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount =
                        constraints.maxWidth >= 680 ? 4 : 2;
                    final aspectRatio =
                        constraints.maxWidth >= 680 ? 1.35 : 1.45;
                    return GridView.count(
                      crossAxisCount: crossAxisCount,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: aspectRatio,
                      children: [
                        _KpiCard(
                          icon: Icons.schedule_rounded,
                          accent: AppTheme.primaryRed,
                          value: '${estimatedHours.toStringAsFixed(1)} h',
                          label: 'Heures regardées',
                          sublabel: 'Estimées',
                        ),
                        _KpiCard(
                          icon: Icons.bookmark_rounded,
                          accent: AppTheme.accentPurple,
                          value: '${myList.length}',
                          label: 'Titres en liste',
                          sublabel: 'Ma Liste',
                        ),
                        _KpiCard(
                          icon: Icons.thumb_up_rounded,
                          accent: AppTheme.gold,
                          value: '$ratingsCount',
                          label: 'Titres évalués',
                          sublabel: 'Vos votes',
                        ),
                        _KpiCard(
                          icon: Icons.local_fire_department_rounded,
                          accent: const Color(0xFFF97316),
                          value: '$streakDays j',
                          label: 'Série en cours',
                          sublabel: streakDays > 0 ? 'Continuez !' : 'À lancer',
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Top genres + Badges (side-by-side on wide screens)
                if (isWide && Responsive.isDesktop(context))
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _GenresBreakdownCard(
                          topGenres: topGenres,
                          totalGenreTags: totalGenreTags,
                          usingCatalogFallback: usingCatalogFallback,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _BadgesCard(
                          badges: badges,
                          unlockedCount: unlockedCount,
                        ),
                      ),
                    ],
                  )
                else ...[
                  _GenresBreakdownCard(
                    topGenres: topGenres,
                    totalGenreTags: totalGenreTags,
                    usingCatalogFallback: usingCatalogFallback,
                  ),
                  const SizedBox(height: 20),
                  _BadgesCard(
                    badges: badges,
                    unlockedCount: unlockedCount,
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  double _estimateWatchHours(List<MediaItem> items) {
    double hours = 0.0;
    for (final item in items) {
      final p = item.watchProgress.clamp(0.05, 1.0);
      switch (item.type) {
        case MediaType.movie:
          hours += p * 2.1;
          break;
        case MediaType.series:
          hours += p * 6.0;
          break;
        case MediaType.anime:
          hours += p * 4.5;
          break;
      }
    }
    return hours;
  }

  String _rankForLevel(int level) {
    if (level >= 10) return 'Légende WaveFlix';
    if (level >= 7) return 'Binge Master';
    if (level >= 5) return 'Curateur';
    if (level >= 3) return 'Cinéphile';
    return 'Découvreur';
  }

  List<_BadgeData> _buildBadges({
    required List<MediaItem> continueWatching,
    required List<MediaItem> myList,
    required int ratingsCount,
    required int totalXp,
    required bool isSignedIn,
  }) {
    final combined = [...continueWatching, ...myList];
    return [
      _BadgeData(
        title: 'Cinéphile',
        subtitle: 'Regarder un premier film',
        icon: Icons.movie_filter_rounded,
        color: AppTheme.primaryRed,
        unlocked:
            continueWatching.any((m) => m.type == MediaType.movie) ||
                continueWatching.isNotEmpty,
      ),
      _BadgeData(
        title: 'Noctambule',
        subtitle: '2+ titres en cours de lecture',
        icon: Icons.nights_stay_rounded,
        color: const Color(0xFF6366F1),
        unlocked: continueWatching.length >= 2,
      ),
      _BadgeData(
        title: 'Explorateur Anime',
        subtitle: 'Ajouter ou lancer un anime',
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xFFEC4899),
        unlocked: combined.any((m) => m.type == MediaType.anime),
      ),
      _BadgeData(
        title: 'Collectionneur',
        subtitle: '3+ titres dans Ma Liste',
        icon: Icons.collections_bookmark_rounded,
        color: AppTheme.accentPurple,
        unlocked: myList.length >= 3,
      ),
      _BadgeData(
        title: 'Critique Averti',
        subtitle: 'Évaluer au moins un titre',
        icon: Icons.rate_review_rounded,
        color: AppTheme.gold,
        unlocked: ratingsCount >= 1,
      ),
      _BadgeData(
        title: 'Membre WaveWatch',
        subtitle: 'Atteindre 100 XP ou se connecter',
        icon: Icons.verified_rounded,
        color: AppTheme.success,
        unlocked: isSignedIn || totalXp >= 100,
      ),
    ];
  }
}

class _XpHeroCard extends StatelessWidget {
  final UserProfile profile;
  final String planName;
  final int level;
  final String rankLabel;
  final int totalXp;
  final int xpInLevel;
  final int xpPerLevel;
  final double xpProgress;

  const _XpHeroCard({
    required this.profile,
    required this.planName,
    required this.level,
    required this.rankLabel,
    required this.totalXp,
    required this.xpInLevel,
    required this.xpPerLevel,
    required this.xpProgress,
  });

  @override
  Widget build(BuildContext context) {
    final xpRemaining = xpPerLevel - xpInLevel;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryRed.withValues(alpha: 0.28),
            AppTheme.accentPurple.withValues(alpha: 0.22),
            AppTheme.surfaceElevated,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.primaryRed.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Color(profile.avatarColorValue),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  UserProfile.iconFromCode(profile.avatarIconCode),
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            planName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            rankLabel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.gold,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.background.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'NIVEAU',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      '$level',
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$totalXp XP au total',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$xpInLevel / $xpPerLevel XP',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(
                  height: 10,
                  width: double.infinity,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                FractionallySizedBox(
                  widthFactor: xpProgress.clamp(0.03, 1.0),
                  child: Container(
                    height: 10,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.primaryRed, AppTheme.accentPurple],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Plus que $xpRemaining XP pour atteindre le niveau ${level + 1}',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String value;
  final String label;
  final String sublabel;

  const _KpiCard({
    required this.icon,
    required this.accent,
    required this.value,
    required this.label,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const Spacer(),
              Text(
                sublabel,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GenresBreakdownCard extends StatelessWidget {
  final List<MapEntry<String, int>> topGenres;
  final int totalGenreTags;
  final bool usingCatalogFallback;

  const _GenresBreakdownCard({
    required this.topGenres,
    required this.totalGenreTags,
    required this.usingCatalogFallback,
  });

  static const _barColors = [
    AppTheme.primaryRed,
    AppTheme.accentPurple,
    Color(0xFF0EA5E9),
    AppTheme.gold,
    AppTheme.success,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: AppTheme.primaryRed,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Genres favoris',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (usingCatalogFallback)
                const Text(
                  'Catalogue',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (topGenres.isEmpty)
            const Text(
              'Regardez ou ajoutez des titres pour découvrir vos genres préférés.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            )
          else
            for (var i = 0; i < topGenres.length; i++) ...[
              _GenreBarRow(
                label: topGenres[i].key,
                count: topGenres[i].value,
                fraction: totalGenreTags == 0
                    ? 0
                    : topGenres[i].value / totalGenreTags,
                color: _barColors[i % _barColors.length],
              ),
              if (i < topGenres.length - 1) const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }
}

class _GenreBarRow extends StatelessWidget {
  final String label;
  final int count;
  final double fraction;
  final Color color;

  const _GenreBarRow({
    required this.label,
    required this.count,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (fraction * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$pct% ($count)',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Container(
                height: 8,
                width: double.infinity,
                color: AppTheme.surfaceElevated,
              ),
              FractionallySizedBox(
                widthFactor: fraction.clamp(0.04, 1.0),
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BadgeData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool unlocked;

  const _BadgeData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.unlocked,
  });
}

class _BadgesCard extends StatelessWidget {
  final List<_BadgeData> badges;
  final int unlockedCount;

  const _BadgesCard({
    required this.badges,
    required this.unlockedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppTheme.gold,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Badges débloqués',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$unlockedCount / ${badges.length}',
                  style: const TextStyle(
                    color: AppTheme.gold,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final badge in badges) _BadgeChip(badge: badge),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final _BadgeData badge;

  const _BadgeChip({required this.badge});

  @override
  Widget build(BuildContext context) {
    final active = badge.unlocked;
    return Tooltip(
      message: badge.subtitle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? badge.color.withValues(alpha: 0.16)
              : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? badge.color.withValues(alpha: 0.55)
                : AppTheme.divider,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              badge.icon,
              size: 16,
              color: active ? badge.color : AppTheme.textMuted,
            ),
            const SizedBox(width: 7),
            Text(
              badge.title,
              style: TextStyle(
                color: active ? AppTheme.textPrimary : AppTheme.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              active ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
              size: 14,
              color: active ? AppTheme.success : AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

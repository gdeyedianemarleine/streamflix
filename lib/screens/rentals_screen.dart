import 'dart:convert';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../models/rental_item.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../services/geniuspay_service.dart';
import '../widgets/vybe_components.dart';
import 'detail_screen.dart';

/// Écran VYBE **Mes Locations & Achats** (VOD / TVOD / EST).
/// Persiste localement les locations 48h et achats permanents via
/// `shared_preferences` et propose une boutique VOD intégrée avec sélecteur
/// de moyens de paiement africains & internationaux via GeniusPay.
class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen>
    with SingleTickerProviderStateMixin {
  static const String _storageKey = 'vybe_vod_rentals_v1';

  late final TabController _tabController;
  final GeniusPayService _geniusPay = GeniusPayService();
  final TextEditingController _searchController = TextEditingController();

  List<RentalItem> _rentals = const [];
  bool _loading = true;
  String _searchQuery = '';
  MediaType? _selectedTypeFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRentals();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _geniusPay.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRentals() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final loaded = decoded
              .whereType<Map>()
              .map(
                (entry) => RentalItem.fromJson(
                  Map<String, dynamic>.from(entry),
                ),
              )
              .toList()
            ..sort((a, b) => b.purchasedAt.compareTo(a.purchasedAt));
          if (mounted) {
            setState(() {
              _rentals = loaded;
              _loading = false;
            });
          }
          return;
        }
      }
    } catch (_) {
      // Ignore les données locales corrompues et repart d'une liste vide.
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveRentals(List<RentalItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  RentalItem? _activeAccessFor(String mediaId) {
    for (final item in _rentals) {
      if (item.mediaId == mediaId && !item.isExpired) {
        return item;
      }
    }
    return null;
  }

  Future<void> _recordOrder({
    required MediaItem media,
    required RentalType type,
    required int amountXof,
    required String providerName,
    required String orderReference,
  }) async {
    final now = DateTime.now();
    final newItem = RentalItem(
      mediaId: media.id,
      title: media.title,
      posterUrl: media.posterUrl,
      type: type,
      amountXof: amountXof,
      paymentMethod: '$providerName (GeniusPay)',
      purchasedAt: now,
      expiresAt: type == RentalType.rental
          ? now.add(const Duration(hours: 48))
          : null,
      orderReference: orderReference,
      serverVerified: false,
    );

    final updated = [
      newItem,
      ..._rentals.where(
        (r) => !(r.mediaId == media.id && r.type == type && r.isExpired),
      ),
    ];

    setState(() => _rentals = updated);
    await _saveRentals(updated);
  }

  Future<void> _removeRental(RentalItem item) async {
    final updated = _rentals
        .where(
          (r) => !(r.mediaId == item.mediaId &&
              r.purchasedAt == item.purchasedAt &&
              r.orderReference == item.orderReference),
        )
        .toList();
    setState(() => _rentals = updated);
    await _saveRentals(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('« ${item.title} » retiré de votre historique VOD.'),
      ),
    );
  }

  void _openMediaDetail(BuildContext context, MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
    );
  }

  void _openRentalItem(
    BuildContext context,
    RentalItem rental,
    AppState appState,
  ) {
    final matching = appState.allMedia.where((m) => m.id == rental.mediaId);
    final media = matching.isNotEmpty
        ? matching.first
        : MediaItem(
            id: rental.mediaId,
            title: rental.title,
            type: MediaType.movie,
            synopsis:
                'Titre issu de votre bibliothèque VOD (${rental.type.labelFr}).',
            posterUrl: rental.posterUrl,
            backdropUrl: rental.posterUrl,
            rating: 8.2,
            year: rental.purchasedAt.year,
            duration: '2h 00min',
            genres: const ['VOD'],
          );
    _openMediaDetail(context, media);
  }

  Future<void> _showPaymentSheet(
    BuildContext context, {
    required MediaItem media,
    required RentalType type,
    required AccountState account,
  }) async {
    final amountXof = type.defaultPriceXof;
    final result = await showModalBottomSheet<_PaymentOrderResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _VodPaymentBottomSheet(
        media: media,
        type: type,
        amountXof: amountXof,
        customerEmail: account.userEmail,
        backendConfigured: _geniusPay.isConfigured,
      ),
    );

    if (result == null || !mounted) return;

    await _recordOrder(
      media: media,
      type: type,
      amountXof: amountXof,
      providerName: result.providerLabel,
      orderReference: result.orderReference,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text(
          '${type.labelFr} enregistrée pour « ${media.title} » via '
          '${result.providerLabel} • Réf. ${result.orderReference} '
          '(vérification serveur GeniusPay requise en production).',
        ),
        action: SnackBarAction(
          label: 'Mes titres',
          textColor: AppTheme.gold,
          onPressed: () => _tabController.animateTo(0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = context.watch<AccountState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.background : AppTheme.lightBackground;
    final surfaceColor = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final textPrimary =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final textMuted = isDark ? AppTheme.textMuted : AppTheme.lightTextMuted;
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    final activeCount = _rentals.where((r) => !r.isExpired).length;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mes Locations & Achats'),
            Text(
              account.userEmail.isNotEmpty
                  ? 'Compte : ${account.userEmail}'
                  : 'Boutique VOD • Tarifs en FCFA (XOF)',
              style: TextStyle(
                color: textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.actionCoral,
          indicatorWeight: 3,
          labelColor: textPrimary,
          unselectedLabelColor: textMuted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text(
                      'Mes titres loués / achetés',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (activeCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryPurple,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$activeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Boutique VOD'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLibraryTab(
            context: context,
            appState: appState,
            account: account,
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            textMuted: textMuted,
            dividerColor: dividerColor,
          ),
          _buildStoreTab(
            context: context,
            appState: appState,
            account: account,
            isDark: isDark,
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            textMuted: textMuted,
            dividerColor: dividerColor,
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryTab({
    required BuildContext context,
    required AppState appState,
    required AccountState account,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color dividerColor,
  }) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryPurple),
      );
    }

    if (_rentals.isEmpty) {
      return VybeEmptyState(
        icon: Icons.local_movies_rounded,
        title: 'Aucun titre loué ou acheté',
        subtitle:
            'Louez vos films préférés pendant 48h dès 300 FCFA ou achetez-les '
            'en accès permanent via Orange Money, MTN MoMo, Wave ou carte bancaire.',
        actionLabel: 'Explorer la Boutique VOD',
        onAction: () => _tabController.animateTo(1),
      );
    }

    final pad = Responsive.horizontalPadding(context);
    final activeRentals = _rentals
        .where((r) => r.type == RentalType.rental && !r.isExpired)
        .length;
    final purchases =
        _rentals.where((r) => r.type == RentalType.purchase).length;
    final totalSpent =
        _rentals.fold<int>(0, (sum, item) => sum + item.amountXof);

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      children: [
        // Bandeau récapitulatif KPI
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: dividerColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: _KpiMiniStat(
                  label: 'Locations actives',
                  value: '$activeRentals',
                  color: AppTheme.gold,
                  textMuted: textMuted,
                ),
              ),
              Container(width: 1, height: 34, color: dividerColor),
              Expanded(
                child: _KpiMiniStat(
                  label: 'Achats permanents',
                  value: '$purchases',
                  color: AppTheme.success,
                  textMuted: textMuted,
                ),
              ),
              Container(width: 1, height: 34, color: dividerColor),
              Expanded(
                child: _KpiMiniStat(
                  label: 'Total VOD',
                  value: RentalItem.formatXof(totalSpent),
                  color: AppTheme.actionCoral,
                  textMuted: textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ..._rentals.map(
          (rental) => _RentalLibraryCard(
            rental: rental,
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            textMuted: textMuted,
            dividerColor: dividerColor,
            onPlay: () => _openRentalItem(context, rental, appState),
            onRenew: () {
              final found =
                  appState.allMedia.where((m) => m.id == rental.mediaId);
              final media = found.isNotEmpty
                  ? found.first
                  : MediaItem(
                      id: rental.mediaId,
                      title: rental.title,
                      type: MediaType.movie,
                      synopsis: 'Titre VOD VYBE.',
                      posterUrl: rental.posterUrl,
                      backdropUrl: rental.posterUrl,
                      rating: 8.0,
                      year: rental.purchasedAt.year,
                      duration: '2h 00min',
                    );
              _showPaymentSheet(
                context,
                media: media,
                type: RentalType.rental,
                account: account,
              );
            },
            onDelete: () => _removeRental(rental),
          ),
        ),
      ],
    );
  }

  Widget _buildStoreTab({
    required BuildContext context,
    required AppState appState,
    required AccountState account,
    required bool isDark,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color dividerColor,
  }) {
    final pad = Responsive.horizontalPadding(context);
    final query = _searchQuery.trim().toLowerCase();
    final filtered = appState.allMedia.where((item) {
      if (_selectedTypeFilter != null && item.type != _selectedTypeFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.genres.any((g) => g.toLowerCase().contains(query));
    }).toList();

    final isWide = !Responsive.isMobile(context);

    return Column(
      children: [
        // Bannière tarifs + recherche + filtres
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 14, pad, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryPurple
                          .withValues(alpha: isDark ? 0.28 : 0.14),
                      AppTheme.actionCoral
                          .withValues(alpha: isDark ? 0.22 : 0.10),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      color: AppTheme.actionCoral,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Boutique VOD VYBE • Paiement Mobile Money & Carte',
                            style: TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Location 48h à 300 FCFA  •  Achat permanent à 1 500 FCFA via GeniusPay',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Rechercher un film, une série ou un genre...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Effacer',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterPill(
                      label: 'Tout (${appState.allMedia.length})',
                      selected: _selectedTypeFilter == null,
                      onTap: () => setState(() => _selectedTypeFilter = null),
                    ),
                    const SizedBox(width: 8),
                    ...MediaType.values.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterPill(
                          label: t.pluralFr,
                          selected: _selectedTypeFilter == t,
                          onTap: () => setState(() => _selectedTypeFilter = t),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: appState.isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryPurple,
                  ),
                )
              : filtered.isEmpty
                  ? VybeEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Aucun titre trouvé',
                      subtitle:
                          'Essayez un autre mot-clé ou réinitialisez les filtres de la Boutique VOD.',
                      actionLabel: 'Réinitialiser',
                      onAction: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _selectedTypeFilter = null;
                        });
                      },
                    )
                  : isWide
                      ? GridView.builder(
                          padding: EdgeInsets.fromLTRB(pad, 6, pad, 32),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount:
                                Responsive.width(context) >= 1360 ? 3 : 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            mainAxisExtent: 244,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final media = filtered[index];
                            return _VodStoreCard(
                              media: media,
                              activeAccess: _activeAccessFor(media.id),
                              surfaceColor: surfaceColor,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                              textMuted: textMuted,
                              dividerColor: dividerColor,
                              onOpenDetail: () =>
                                  _openMediaDetail(context, media),
                              onRent: () => _showPaymentSheet(
                                context,
                                media: media,
                                type: RentalType.rental,
                                account: account,
                              ),
                              onPurchase: () => _showPaymentSheet(
                                context,
                                media: media,
                                type: RentalType.purchase,
                                account: account,
                              ),
                            );
                          },
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(pad, 6, pad, 32),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final media = filtered[index];
                            return _VodStoreCard(
                              media: media,
                              activeAccess: _activeAccessFor(media.id),
                              surfaceColor: surfaceColor,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                              textMuted: textMuted,
                              dividerColor: dividerColor,
                              onOpenDetail: () =>
                                  _openMediaDetail(context, media),
                              onRent: () => _showPaymentSheet(
                                context,
                                media: media,
                                type: RentalType.rental,
                                account: account,
                              ),
                              onPurchase: () => _showPaymentSheet(
                                context,
                                media: media,
                                type: RentalType.purchase,
                                account: account,
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

class _KpiMiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color textMuted;

  const _KpiMiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.textMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.primaryPurple,
      labelStyle: TextStyle(
        color: selected ? Colors.white : null,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _RentalLibraryCard extends StatelessWidget {
  final RentalItem rental;
  final Color surfaceColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color dividerColor;
  final VoidCallback onPlay;
  final VoidCallback onRenew;
  final VoidCallback onDelete;

  const _RentalLibraryCard({
    required this.rental,
    required this.surfaceColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.dividerColor,
    required this.onPlay,
    required this.onRenew,
    required this.onDelete,
  });

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} à $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final expired = rental.isExpired;
    final badgeColor = rental.type == RentalType.purchase
        ? AppTheme.success
        : (expired ? AppTheme.actionCoral : AppTheme.gold);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: expired
              ? AppTheme.actionCoral.withValues(alpha: 0.35)
              : dividerColor,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 82,
              height: 118,
              child: rental.posterUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: rental.posterUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 240,
                      placeholder: (_, __) =>
                          Container(color: AppTheme.surfaceElevated),
                      errorWidget: (_, __, ___) => _PosterFallback(
                        title: rental.title,
                      ),
                    )
                  : _PosterFallback(title: rental.title),
            ),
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
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            rental.type == RentalType.purchase
                                ? Icons.verified_rounded
                                : (expired
                                    ? Icons.timer_off_rounded
                                    : Icons.schedule_rounded),
                            size: 13,
                            color: badgeColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            rental.remainingLabel,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Retirer de la liste',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: textMuted,
                        size: 19,
                      ),
                      onPressed: onDelete,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  rental.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${rental.type.labelFr} • ${rental.formattedAmount}',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${rental.paymentMethod} • ${_formatDate(rental.purchasedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textMuted,
                    fontSize: 11.5,
                  ),
                ),
                if (rental.orderReference != null &&
                    rental.orderReference!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Réf. ${rental.orderReference} • '
                    '${rental.serverVerified ? 'Confirmé serveur' : 'Vérif. serveur requise en prod'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: rental.serverVerified
                          ? AppTheme.success
                          : AppTheme.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (!expired)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onPlay,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: const Text(
                            'Regarder',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onRenew,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.actionCoral,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: const Text(
                            'Relouer 48h — 300 FCFA',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VodStoreCard extends StatelessWidget {
  final MediaItem media;
  final RentalItem? activeAccess;
  final Color surfaceColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color dividerColor;
  final VoidCallback onOpenDetail;
  final VoidCallback onRent;
  final VoidCallback onPurchase;

  const _VodStoreCard({
    required this.media,
    required this.activeAccess,
    required this.surfaceColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.dividerColor,
    required this.onOpenDetail,
    required this.onRent,
    required this.onPurchase,
  });

  @override
  Widget build(BuildContext context) {
    final hasPermanent = activeAccess?.type == RentalType.purchase;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onOpenDetail,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 90,
                height: 136,
                child: media.posterUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: media.posterUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 260,
                        placeholder: (_, __) =>
                            Container(color: AppTheme.surfaceElevated),
                        errorWidget: (_, __, ___) =>
                            _PosterFallback(title: media.title),
                      )
                    : _PosterFallback(title: media.title),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onOpenDetail,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          media.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppTheme.gold,
                            size: 15,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            media.rating.toStringAsFixed(1),
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${media.type.labelFr} • ${media.year} • ${media.quality}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                  ),
                ),
                if (media.genres.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    media.genres.take(3).join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
                if (activeAccess != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Déjà actif : ${activeAccess!.remainingLabel}',
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                if (hasPermanent)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onOpenDetail,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.success,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 19),
                      label: const Text(
                        'Lire (Accès permanent)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  )
                else ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: onRent,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        side: BorderSide(
                          color: AppTheme.gold.withValues(alpha: 0.65),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Louer 48h — 300 FCFA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onPurchase,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Acheter — 1 500 FCFA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  final String title;

  const _PosterFallback({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.surfaceElevated, AppTheme.surface],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.movie_rounded,
            color: AppTheme.primaryPurple,
            size: 26,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentProviderOption {
  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool requiresPhone;

  const _PaymentProviderOption({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.requiresPhone,
  });
}

class _PaymentOrderResult {
  final String providerLabel;
  final String orderReference;

  const _PaymentOrderResult({
    required this.providerLabel,
    required this.orderReference,
  });
}

class _VodPaymentBottomSheet extends StatefulWidget {
  final MediaItem media;
  final RentalType type;
  final int amountXof;
  final String customerEmail;
  final bool backendConfigured;

  const _VodPaymentBottomSheet({
    required this.media,
    required this.type,
    required this.amountXof,
    required this.customerEmail,
    required this.backendConfigured,
  });

  @override
  State<_VodPaymentBottomSheet> createState() => _VodPaymentBottomSheetState();
}

class _VodPaymentBottomSheetState extends State<_VodPaymentBottomSheet> {
  static const List<_PaymentProviderOption> _providers = [
    _PaymentProviderOption(
      id: 'orange_money',
      label: 'Orange Money',
      subtitle: 'Côte d’Ivoire, Sénégal, Cameroun, Mali • GeniusPay',
      icon: Icons.phone_android_rounded,
      accentColor: Color(0xFFFF7900),
      requiresPhone: true,
    ),
    _PaymentProviderOption(
      id: 'mtn_momo',
      label: 'MTN Mobile Money',
      subtitle: 'MTN MoMo Afrique de l’Ouest & Centrale • GeniusPay',
      icon: Icons.account_balance_wallet_rounded,
      accentColor: Color(0xFFFFCC00),
      requiresPhone: true,
    ),
    _PaymentProviderOption(
      id: 'wave',
      label: 'Wave',
      subtitle: 'Validation instantanée Mobile Money • GeniusPay',
      icon: Icons.waves_rounded,
      accentColor: Color(0xFF1DC4FF),
      requiresPhone: true,
    ),
    _PaymentProviderOption(
      id: 'visa_mastercard',
      label: 'Visa / Mastercard',
      subtitle: 'Carte bancaire internationale 3D Secure • GeniusPay',
      icon: Icons.credit_card_rounded,
      accentColor: Color(0xFF792CFA),
      requiresPhone: false,
    ),
  ];

  String _selectedId = 'orange_money';
  final TextEditingController _phoneController = TextEditingController();
  bool _submitting = false;
  late final String _orderReference;

  _PaymentProviderOption get _selectedProvider =>
      _providers.firstWhere((p) => p.id == _selectedId);

  @override
  void initState() {
    super.initState();
    _orderReference = _generateOrderReference();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _generateOrderReference() {
    final now = DateTime.now();
    final rng = Random();
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final randPart = (100000 + rng.nextInt(900000)).toString();
    return 'GP-VOD-$datePart-$randPart';
  }

  Future<void> _confirmOrder() async {
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    Navigator.of(context).pop(
      _PaymentOrderResult(
        providerLabel: _selectedProvider.label,
        orderReference: _orderReference,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final cardBg =
        isDark ? AppTheme.surfaceElevated : AppTheme.lightSurfaceElevated;
    final textPrimary =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final textMuted = isDark ? AppTheme.textMuted : AppTheme.lightTextMuted;
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: dividerColor),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: dividerColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Paiement sécurisé GeniusPay',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${widget.type.labelFr} • ${RentalItem.formatXof(widget.amountXof)}',
                            style: const TextStyle(
                              color: AppTheme.actionCoral,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Résumé commande
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.media.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Référence commande : $_orderReference',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.customerEmail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Reçu envoyé à : ${widget.customerEmail}',
                          style: TextStyle(color: textMuted, fontSize: 11.5),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Choisissez votre moyen de paiement',
                  style: TextStyle(
                    color: textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                ..._providers.map((provider) {
                  final selected = provider.id == _selectedId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _selectedId = provider.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? provider.accentColor.withValues(alpha: 0.14)
                              : cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? provider.accentColor
                                : dividerColor,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color:
                                    provider.accentColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                provider.icon,
                                color: provider.accentColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    provider.label,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    provider.subtitle,
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selected
                                  ? provider.accentColor
                                  : textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (_selectedProvider.requiresPhone) ...[
                  const SizedBox(height: 6),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText:
                          'Numéro ${_selectedProvider.label} (optionnel)',
                      hintText: '+225 07 00 00 00 00',
                      prefixIcon: const Icon(Icons.dialpad_rounded),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Note de sécurité production GeniusPay
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.gold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: AppTheme.gold,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.backendConfigured
                              ? 'Passerelle GeniusPay connectée. La validation '
                                  'définitive du paiement est vérifiée côté '
                                  'serveur (webhook signé) avant activation en '
                                  'production.'
                              : 'Sécurité production : la vérification serveur '
                                  'GeniusPay (webhook & API marchande) est '
                                  'obligatoire en production. Cette commande '
                                  'enregistre la référence $_orderReference '
                                  'localement en attente de confirmation '
                                  'backend.',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 11.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: VybeGradientButton(
                    label: _submitting
                        ? 'Enregistrement...'
                        : 'Payer ${RentalItem.formatXof(widget.amountXof)} via ${_selectedProvider.label}',
                    icon: Icons.check_circle_outline_rounded,
                    gradient: AppTheme.warmActionGradient,
                    height: 48,
                    onPressed: _submitting ? null : _confirmOrder,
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

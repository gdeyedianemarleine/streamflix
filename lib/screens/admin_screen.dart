import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/api_config.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../providers/downloads_state.dart';
import '../services/geniuspay_service.dart';
import '../services/smart_route_engine.dart';
import 'player_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final SmartRouteEngine _routeEngine = SmartRouteEngine();
  final GeniusPayService _geniusPay = GeniusPayService();

  bool _probing = false;
  RouteHealth? _bestCatalogRoute;
  RouteHealth? _bestStreamRoute;
  String _catalogFilter = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _runRouteProbe();
  }

  Future<void> _runRouteProbe() async {
    setState(() => _probing = true);
    final results = await Future.wait([
      _routeEngine.selectBestRoute(
        type: 'catalog',
        fallbackUrls: [ApiConfig.apiBaseUrl],
      ),
      _routeEngine.selectBestRoute(
        type: 'stream',
        fallbackUrls: [
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
        ],
      ),
    ]);
    if (!mounted) return;
    setState(() {
      _bestCatalogRoute = results[0];
      _bestStreamRoute = results[1];
      _probing = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _routeEngine.dispose();
    _geniusPay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();
    if (!account.isSuperAdmin) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Accès restreint')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Cet espace est réservé au Super Admin (${AccountState.superAdminEmail}).',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            ),
          ),
        ),
      );
    }

    final appState = context.watch<AppState>();
    final downloads = context.watch<DownloadsState>();
    final pad = Responsive.horizontalPadding(context);

    final filteredMedia = _catalogFilter.trim().isEmpty
        ? appState.allMedia
        : appState.allMedia
            .where((m) =>
                m.title.toLowerCase().contains(_catalogFilter.toLowerCase()))
            .toList();

    final directCount =
        appState.allMedia.where((m) => m.hasDirectStream).length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Row(
          children: [
            Icon(Icons.admin_panel_settings_rounded, color: AppTheme.gold),
            SizedBox(width: 8),
            Text('Super Admin WaveFlix'),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.gold,
          labelColor: Colors.white,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(text: 'Aperçu'),
            Tab(text: 'Catalogue'),
            Tab(text: 'Routes'),
            Tab(text: 'Paiements'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Aperçu
          ListView(
            padding: EdgeInsets.all(pad),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SUPER ADMIN ACTIF',
                      style: TextStyle(
                        color: AppTheme.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      account.userEmail,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Plan actif : ${account.currentPlan.name} • ${account.currentPlan.formattedAmount(annual: account.isAnnualBilling)}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: Responsive.isMobile(context) ? 2 : 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  _AdminKpi(
                    label: 'Catalogue total',
                    value: '${appState.allMedia.length}',
                    color: AppTheme.primaryRed,
                  ),
                  _AdminKpi(
                    label: 'Flux directs HD',
                    value: '$directCount',
                    color: AppTheme.success,
                  ),
                  _AdminKpi(
                    label: 'Profils locaux',
                    value: '${account.profiles.length}',
                    color: AppTheme.accentPurple,
                  ),
                  _AdminKpi(
                    label: 'Téléchargements',
                    value: '${downloads.items.length}',
                    color: AppTheme.gold,
                  ),
                ],
              ),
            ],
          ),

          // 2. Catalogue
          Column(
            children: [
              Padding(
                padding: EdgeInsets.all(pad),
                child: TextField(
                  onChanged: (v) => setState(() => _catalogFilter = v),
                  decoration: const InputDecoration(
                    hintText: 'Filtrer le catalogue...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                  itemCount: filteredMedia.length,
                  separatorBuilder: (_, __) =>
                      const Divider(color: AppTheme.divider, height: 1),
                  itemBuilder: (context, i) {
                    final item = filteredMedia[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.title),
                      subtitle: Text(
                        '${item.type.labelFr} • ${item.year} • ${item.hasDirectStream ? 'Flux direct MP4' : 'API / Source'}',
                        style: TextStyle(
                          color: item.hasDirectStream
                              ? AppTheme.success
                              : AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Tester la lecture',
                        icon: const Icon(
                          Icons.play_circle_fill_rounded,
                          color: AppTheme.primaryRed,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PlayerScreen(item: item),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          // 3. Routes
          ListView(
            padding: EdgeInsets.all(pad),
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryRed,
                ),
                onPressed: _probing ? null : _runRouteProbe,
                icon: _probing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(_probing
                    ? 'Analyse des routes...'
                    : 'Tester les routes maintenant'),
              ),
              const SizedBox(height: 16),
              _RouteCard(title: 'Meilleure route Catalogue', route: _bestCatalogRoute),
              const SizedBox(height: 12),
              _RouteCard(title: 'Meilleure route Streaming', route: _bestStreamRoute),
            ],
          ),

          // 4. Paiements GeniusPay
          ListView(
            padding: EdgeInsets.all(pad),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Passerelle GeniusPay',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _geniusPay.isConfigured
                          ? 'Backend connecté : ${GeniusPayService.backendBaseUrl}'
                          : 'Backend non défini dans ce build (compilez avec --dart-define=PAYMENTS_BACKEND_URL=...).',
                      style: TextStyle(
                        color: _geniusPay.isConfigured
                            ? AppTheme.success
                            : AppTheme.gold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Clés API secrètes stockées exclusivement côté serveur (jamais dans l\'APK).',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Historique de facturation réel',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (account.billingHistory.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Aucune transaction réelle enregistrée pour le moment.',
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                )
              else
                ...account.billingHistory.map(
                  (inv) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.receipt_long_rounded,
                        color: AppTheme.success),
                    title: Text('${inv.planName} • ${inv.amount}'),
                    subtitle: Text('${inv.id} • ${inv.dateLabel}'),
                    trailing: Text(
                      inv.status,
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminKpi extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _AdminKpi({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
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
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  final String title;
  final RouteHealth? route;

  const _RouteCard({required this.title, required this.route});

  @override
  Widget build(BuildContext context) {
    final r = route;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 6),
          if (r == null)
            const Text('Aucune route mesurée.',
                style: TextStyle(color: AppTheme.textMuted))
          else ...[
            Text(
              r.url,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              '${r.healthy ? 'En ligne' : 'Dégradée'} • Latence : ${r.latencyMs} ms',
              style: TextStyle(
                color: r.healthy ? AppTheme.success : AppTheme.primaryRed,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

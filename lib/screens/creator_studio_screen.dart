import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

enum _EncodingStatus {
  encoding,
  ready,
  published,
}

extension _EncodingStatusX on _EncodingStatus {
  String get label => switch (this) {
        _EncodingStatus.encoding => 'En encodage HLS 1080p',
        _EncodingStatus.ready => 'Prêt à publier',
        _EncodingStatus.published => 'Publié',
      };

  Color get color => switch (this) {
        _EncodingStatus.encoding => AppTheme.gold,
        _EncodingStatus.ready => AppTheme.accentPurple,
        _EncodingStatus.published => AppTheme.success,
      };
}

class _CreatorProject {
  final String id;
  final String title;
  final String type;
  final int year;
  final String language;
  final String sourceUrl;
  final String synopsis;
  final String territorialRights;
  _EncodingStatus status;
  double progress;
  int views;
  double watchHours;
  int revenueFcfa;

  _CreatorProject({
    required this.id,
    required this.title,
    required this.type,
    required this.year,
    required this.language,
    required this.sourceUrl,
    required this.synopsis,
    required this.territorialRights,
    required this.status,
    required this.progress,
    this.views = 0,
    this.watchHours = 0,
    this.revenueFcfa = 0,
  });
}

class _TerritoryRight {
  final String region;
  final String countriesHint;
  final String licenseType;
  final int audienceSharePct;
  final int cpmFcfa;
  bool enabled;

  _TerritoryRight({
    required this.region,
    required this.countriesHint,
    required this.licenseType,
    required this.audienceSharePct,
    required this.cpmFcfa,
    required this.enabled,
  });
}

class CreatorStudioScreen extends StatefulWidget {
  const CreatorStudioScreen({super.key});

  @override
  State<CreatorStudioScreen> createState() => _CreatorStudioScreenState();
}

class _CreatorStudioScreenState extends State<CreatorStudioScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  Timer? _encodingTimer;

  // Formulaire Importer
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _yearController = TextEditingController(text: '2026');
  final _urlController = TextEditingController();
  final _synopsisController = TextEditingController();

  String _selectedType = 'Film';
  String _selectedLanguage = 'VF';
  String _selectedTerritory = 'Mondial';

  static const List<String> _projectTypes = [
    'Film',
    'Série',
    'Documentaire',
    'Animation',
    'Audio',
  ];

  static const List<String> _languages = [
    'VF',
    'VOSTFR',
    'MULTI',
  ];

  static const List<String> _territories = [
    'Mondial',
    'Afrique',
    'Europe',
  ];

  String _queueFilter = 'Tous';

  // Projets du créateur
  late final List<_CreatorProject> _projects;

  // Matrice des droits territoriaux
  late final List<_TerritoryRight> _territoryMatrix;

  // Politiques DRM & Filigrane
  bool _drmWidevineFairPlay = true;
  bool _dynamicWatermark = true;
  bool _antiVpnGeoFence = true;
  bool _encryptedOfflineDownload = false;

  // Versement GeniusPay
  bool _payoutRequested = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    _projects = [
      _CreatorProject(
        id: 'CR-101',
        title: 'Les Ombres d’Abidjan',
        type: 'Film',
        year: 2025,
        language: 'VF',
        sourceUrl: 'https://cdn.waveflix.ci/masters/ombres-abidjan.m3u8',
        synopsis:
            'Un polar nocturne haletant au cœur du Plateau où un journaliste enquête sur un réseau d’influence.',
        territorialRights: 'Mondial',
        status: _EncodingStatus.published,
        progress: 1.0,
        views: 68420,
        watchHours: 19480,
        revenueFcfa: 582000,
      ),
      _CreatorProject(
        id: 'CR-102',
        title: 'Lagune Express — Saison 1',
        type: 'Série',
        year: 2026,
        language: 'MULTI',
        sourceUrl: 'https://cdn.waveflix.ci/masters/lagune-express-s1.m3u8',
        synopsis:
            'Six destins croisés à bord des bateaux-bus d’Abidjan entre ambitions, trahisons et espoirs.',
        territorialRights: 'Afrique',
        status: _EncodingStatus.published,
        progress: 1.0,
        views: 54190,
        watchHours: 17320,
        revenueFcfa: 476500,
      ),
      _CreatorProject(
        id: 'CR-103',
        title: 'Rythmes du Sahel (Sessions Studio)',
        type: 'Audio',
        year: 2026,
        language: 'VOSTFR',
        sourceUrl: 'https://cdn.waveflix.ci/audio/rythmes-du-sahel.mp3',
        synopsis:
            'Album live acoustique réunissant kora, balafon et arrangements électroniques contemporains.',
        territorialRights: 'Mondial',
        status: _EncodingStatus.published,
        progress: 1.0,
        views: 26310,
        watchHours: 5880,
        revenueFcfa: 186500,
      ),
      _CreatorProject(
        id: 'CR-104',
        title: 'Les Gardiens de la Comoé',
        type: 'Documentaire',
        year: 2026,
        language: 'VF',
        sourceUrl: 'https://cdn.waveflix.ci/masters/gardiens-comoe.mp4',
        synopsis:
            'Immersion rare auprès des écogardes qui protègent la biodiversité du parc national de la Comoé.',
        territorialRights: 'Europe',
        status: _EncodingStatus.ready,
        progress: 1.0,
        views: 0,
        watchHours: 0,
        revenueFcfa: 0,
      ),
      _CreatorProject(
        id: 'CR-105',
        title: 'Kofi & la Cité Solaire',
        type: 'Animation',
        year: 2026,
        language: 'MULTI',
        sourceUrl: 'https://cdn.waveflix.ci/masters/kofi-cite-solaire.mp4',
        synopsis:
            'Un jeune inventeur découvre une source d’énergie ancienne cachée sous une métropole afro-futuriste.',
        territorialRights: 'Mondial',
        status: _EncodingStatus.encoding,
        progress: 0.42,
        views: 0,
        watchHours: 0,
        revenueFcfa: 0,
      ),
    ];

    _territoryMatrix = [
      _TerritoryRight(
        region: 'Afrique de l\'Ouest',
        countriesHint: 'CI, SN, BJ, TG, ML, BF, GH, NG',
        licenseType: 'SVOD + AVOD Exclusif',
        audienceSharePct: 54,
        cpmFcfa: 2450,
        enabled: true,
      ),
      _TerritoryRight(
        region: 'Afrique Centrale',
        countriesHint: 'CM, GA, CG, CD, TD, GQ',
        licenseType: 'SVOD Standard',
        audienceSharePct: 22,
        cpmFcfa: 2150,
        enabled: true,
      ),
      _TerritoryRight(
        region: 'Europe',
        countriesHint: 'FR, BE, CH, UK, DE',
        licenseType: 'SVOD Diaspora HD/4K',
        audienceSharePct: 16,
        cpmFcfa: 3800,
        enabled: true,
      ),
      _TerritoryRight(
        region: 'Amérique du Nord',
        countriesHint: 'CA, US',
        licenseType: 'SVOD International',
        audienceSharePct: 8,
        cpmFcfa: 4100,
        enabled: false,
      ),
    ];

    _encodingTimer = Timer.periodic(
      const Duration(milliseconds: 950),
      (_) => _tickEncodingQueue(),
    );
  }

  void _tickEncodingQueue() {
    bool changed = false;
    for (final project in _projects) {
      if (project.status == _EncodingStatus.encoding) {
        project.progress = (project.progress + 0.08).clamp(0.0, 1.0);
        if (project.progress >= 1.0) {
          project.status = _EncodingStatus.ready;
        }
        changed = true;
      }
    }
    if (changed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _encodingTimer?.cancel();
    _tabController.dispose();
    _titleController.dispose();
    _yearController.dispose();
    _urlController.dispose();
    _synopsisController.dispose();
    super.dispose();
  }

  // Statistiques agrégées
  int get _totalViews => _projects.fold(0, (sum, p) => sum + p.views);
  double get _totalWatchHours =>
      _projects.fold(0.0, (sum, p) => sum + p.watchHours);
  int get _publishedCount =>
      _projects.where((p) => p.status == _EncodingStatus.published).length;
  int get _encodingCount =>
      _projects.where((p) => p.status == _EncodingStatus.encoding).length;
  int get _totalRevenueFcfa =>
      _projects.fold(0, (sum, p) => sum + p.revenueFcfa);
  int get _availablePayoutFcfa => (_totalRevenueFcfa * 0.78).round();
  int get _pendingPayoutFcfa => _totalRevenueFcfa - _availablePayoutFcfa;

  static String _formatNumber(int value) {
    final raw = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final remaining = raw.length - i;
      buffer.write(raw[i]);
      if (remaining > 1 && (remaining - 1) % 3 == 0) {
        buffer.write(' ');
      }
    }
    return buffer.toString();
  }

  static IconData _iconForType(String type) {
    return switch (type) {
      'Film' => Icons.movie_creation_rounded,
      'Série' => Icons.live_tv_rounded,
      'Documentaire' => Icons.public_rounded,
      'Animation' => Icons.auto_awesome_rounded,
      'Audio' => Icons.graphic_eq_rounded,
      _ => Icons.play_circle_outline_rounded,
    };
  }

  String? _validateDirectUrl(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) {
      return 'Veuillez saisir une URL source directe.';
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Entrez une URL valide commençant par http:// ou https://.';
    }
    final pathLower = uri.path.toLowerCase();
    final validExt = pathLower.endsWith('.mp4') ||
        pathLower.endsWith('.m3u8') ||
        pathLower.endsWith('.mp3');
    if (!validExt) {
      return 'L\'URL doit pointer vers un fichier .mp4, .m3u8 ou .mp3.';
    }
    return null;
  }

  void _submitProject() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final title = _titleController.text.trim();
    final year = int.tryParse(_yearController.text.trim()) ?? 2026;
    final sourceUrl = _urlController.text.trim();
    final synopsis = _synopsisController.text.trim();

    final newProject = _CreatorProject(
      id: 'CR-${100 + _projects.length + 1}',
      title: title,
      type: _selectedType,
      year: year,
      language: _selectedLanguage,
      sourceUrl: sourceUrl,
      synopsis: synopsis,
      territorialRights: _selectedTerritory,
      status: _EncodingStatus.encoding,
      progress: 0.08,
    );

    setState(() {
      _projects.insert(0, newProject);
      _queueFilter = 'Tous';
      _titleController.clear();
      _yearController.text = '2026';
      _urlController.clear();
      _synopsisController.clear();
      _selectedType = 'Film';
      _selectedLanguage = 'VF';
      _selectedTerritory = 'Mondial';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '« $title » ajouté à la file d\'encodage HLS 1080p.',
        ),
      ),
    );

    _tabController.animateTo(2);
  }

  void _togglePublish(_CreatorProject project, bool shouldPublish) {
    if (project.status == _EncodingStatus.encoding) return;
    setState(() {
      if (shouldPublish) {
        project.status = _EncodingStatus.published;
        if (project.views == 0) {
          project.views = 1240;
          project.watchHours = 310;
          project.revenueFcfa = 14500;
        }
      } else {
        project.status = _EncodingStatus.ready;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          shouldPublish
              ? '« ${project.title} » est maintenant publié sur WaveFlix.'
              : '« ${project.title} » a été dépublié.',
        ),
      ),
    );
  }

  Future<void> _requestGeniusPayPayout() async {
    if (_payoutRequested) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Demander un versement GeniusPay'),
        content: Text(
          'Confirmez-vous le versement de ${_formatNumber(_availablePayoutFcfa)} FCFA vers votre compte GeniusPay (Mobile Money / XOF) ?',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer le versement'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _payoutRequested = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Versement de ${_formatNumber(_availablePayoutFcfa)} FCFA programmé via GeniusPay.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Row(
          children: [
            Icon(Icons.video_camera_front_rounded, color: AppTheme.primaryRed),
            SizedBox(width: 10),
            Text('Studio Créateur'),
          ],
        ),
        actions: [
          if (_encodingCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 11,
                      height: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.gold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$_encodingCount en cours',
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppTheme.primaryRed,
          indicatorWeight: 3,
          labelColor: AppTheme.textPrimary,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          tabs: const [
            Tab(
              icon: Icon(Icons.dashboard_rounded, size: 18),
              text: 'Tableau de bord',
            ),
            Tab(
              icon: Icon(Icons.cloud_upload_rounded, size: 18),
              text: 'Importer',
            ),
            Tab(
              icon: Icon(Icons.movie_filter_rounded, size: 18),
              text: 'Encodage & Publication',
            ),
            Tab(
              icon: Icon(Icons.shield_rounded, size: 18),
              text: 'Droits & Revenus',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboardTab(context),
          _buildImportTab(context),
          _buildEncodingQueueTab(context),
          _buildRightsAndRevenueTab(context),
        ],
      ),
    );
  }

  // =========================================================================
  // ONGLET 1 : TABLEAU DE BORD
  // =========================================================================
  Widget _buildDashboardTab(BuildContext context) {
    final pad = Responsive.horizontalPadding(context);
    final isWide = !Responsive.isMobile(context);

    final topProjects = [..._projects]
      ..sort((a, b) => b.views.compareTo(a.views));
    final maxViews =
        topProjects.isEmpty || topProjects.first.views == 0
            ? 1
            : topProjects.first.views;

    const barColors = [
      AppTheme.primaryRed,
      AppTheme.accentPurple,
      AppTheme.gold,
      AppTheme.success,
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bannière Créateur
              Container(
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
                child: Wrap(
                  spacing: 16,
                  runSpacing: 14,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                color: AppTheme.gold,
                                size: 14,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'CRÉATEUR PARTENAIRE WAVEFLIX',
                                style: TextStyle(
                                  color: AppTheme.gold,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Pilotez votre catalogue & vos revenus',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Distribution HLS 1080p, protection DRM et paiements FCFA via GeniusPay.',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _tabController.animateTo(1),
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text(
                        'Importer un titre',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Grille KPI Créateur
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 700 ? 4 : 2;
                  final aspectRatio = constraints.maxWidth >= 700 ? 1.45 : 1.38;
                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: aspectRatio,
                    children: [
                      _StudioKpiCard(
                        icon: Icons.visibility_rounded,
                        accent: AppTheme.primaryRed,
                        value: _formatNumber(_totalViews),
                        label: 'Vues totales',
                        trend: '+18,4 %',
                      ),
                      _StudioKpiCard(
                        icon: Icons.schedule_rounded,
                        accent: AppTheme.accentPurple,
                        value: '${_formatNumber(_totalWatchHours.round())} h',
                        label: 'Heures visionnées',
                        trend: '+12,1 %',
                      ),
                      _StudioKpiCard(
                        icon: Icons.video_library_rounded,
                        accent: AppTheme.success,
                        value: '$_publishedCount / ${_projects.length}',
                        label: 'Titres publiés',
                        trend: _encodingCount > 0
                            ? '$_encodingCount encodage'
                            : 'À jour',
                      ),
                      _StudioKpiCard(
                        icon: Icons.payments_rounded,
                        accent: AppTheme.gold,
                        value: '${_formatNumber(_totalRevenueFcfa)} FCFA',
                        label: 'Revenus estimés',
                        trend: 'GeniusPay',
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),

              // Barres de performance
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _buildTitlePerformanceCard(
                        topProjects,
                        maxViews,
                        barColors,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: _buildAudienceMixCard(),
                    ),
                  ],
                )
              else ...[
                _buildTitlePerformanceCard(topProjects, maxViews, barColors),
                const SizedBox(height: 16),
                _buildAudienceMixCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitlePerformanceCard(
    List<_CreatorProject> topProjects,
    int maxViews,
    List<Color> barColors,
  ) {
    final visible = topProjects.take(4).toList();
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
          const Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppTheme.primaryRed),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Performance par titre',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '30 derniers jours',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < visible.length; i++) ...[
            _PerformanceBarRow(
              title: visible[i].title,
              subtitle:
                  '${visible[i].type} • ${visible[i].language} • ${_formatNumber(visible[i].revenueFcfa)} FCFA',
              valueLabel: '${_formatNumber(visible[i].views)} vues',
              fraction: visible[i].views == 0
                  ? 0.03
                  : (visible[i].views / maxViews).clamp(0.05, 1.0),
              color: barColors[i % barColors.length],
            ),
            if (i < visible.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildAudienceMixCard() {
    const metrics = [
      ('Taux de complétion moyen', '78 %', 0.78, AppTheme.success),
      ('Lecture HD / 1080p', '86 %', 0.86, AppTheme.primaryRed),
      ('Part d\'audience Mobile', '69 %', 0.69, AppTheme.accentPurple),
      ('Engagement Abonnés', '92 %', 0.92, AppTheme.gold),
    ];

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
          const Row(
            children: [
              Icon(Icons.insights_rounded, color: AppTheme.gold),
              SizedBox(width: 8),
              Text(
                'Qualité & Engagement',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < metrics.length; i++) ...[
            _PerformanceBarRow(
              title: metrics[i].$1,
              valueLabel: metrics[i].$2,
              fraction: metrics[i].$3,
              color: metrics[i].$4,
            ),
            if (i < metrics.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  // =========================================================================
  // ONGLET 2 : IMPORTER
  // =========================================================================
  Widget _buildImportTab(BuildContext context) {
    final pad = Responsive.horizontalPadding(context);
    final isWide = !Responsive.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.divider),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.cloud_upload_rounded,
                        color: AppTheme.primaryRed,
                        size: 24,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Soumettre un nouveau projet vidéo ou audio',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Votre flux sera vérifié puis envoyé automatiquement dans la file d\'encodage HLS 1080p.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Titre
                  const _FieldLabel('Titre du projet *'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Ex. Le Souffle du Fleuve',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Le titre est obligatoire.';
                      if (v.length < 2) {
                        return 'Le titre doit contenir au moins 2 caractères.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Type + Année
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _buildTypeDropdown()),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: _buildYearField()),
                      ],
                    )
                  else ...[
                    _buildTypeDropdown(),
                    const SizedBox(height: 16),
                    _buildYearField(),
                  ],
                  const SizedBox(height: 16),

                  // Langue
                  const _FieldLabel('Langue *'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: _languages.map((lang) {
                      final selected = _selectedLanguage == lang;
                      return ChoiceChip(
                        label: Text(lang),
                        selected: selected,
                        selectedColor: AppTheme.primaryRed,
                        backgroundColor: AppTheme.surfaceElevated,
                        labelStyle: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedLanguage = lang),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // URL source directe
                  const _FieldLabel('URL source directe (.mp4 / .m3u8 / .mp3) *'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'https://cdn.studio.ci/mon-film.mp4',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                    validator: _validateDirectUrl,
                  ),
                  const SizedBox(height: 16),

                  // Synopsis
                  const _FieldLabel('Synopsis *'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _synopsisController,
                    maxLines: 4,
                    minLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'Résumez l\'intrigue, les thèmes ou l\'univers sonore de votre œuvre...',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Le synopsis est obligatoire.';
                      if (v.length < 15) {
                        return 'Décrivez votre projet en au moins 15 caractères.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Droits territoriaux
                  const _FieldLabel('Droits territoriaux *'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: _territories.map((territory) {
                      final selected = _selectedTerritory == territory;
                      return ChoiceChip(
                        avatar: Icon(
                          Icons.public_rounded,
                          size: 16,
                          color: selected
                              ? Colors.white
                              : AppTheme.textSecondary,
                        ),
                        label: Text(territory),
                        selected: selected,
                        selectedColor: AppTheme.accentPurple,
                        backgroundColor: AppTheme.surfaceElevated,
                        labelStyle: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedTerritory = territory),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Bouton de soumission
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _submitProject,
                      icon: const Icon(Icons.rocket_launch_rounded),
                      label: const Text(
                        'Ajouter à la file d\'encodage',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Type de contenu *'),
        const SizedBox(height: 6),
        InputDecorator(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.category_rounded),
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedType,
              isExpanded: true,
              dropdownColor: AppTheme.surfaceElevated,
              iconEnabledColor: AppTheme.textSecondary,
              items: _projectTypes
                  .map(
                    (type) => DropdownMenuItem<String>(
                      value: type,
                      child: Row(
                        children: [
                          Icon(
                            _iconForType(type),
                            size: 18,
                            color: AppTheme.primaryRed,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            type,
                            style: const TextStyle(color: AppTheme.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedType = value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildYearField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Année *'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _yearController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText: '2026',
            prefixIcon: Icon(Icons.calendar_today_rounded),
          ),
          validator: (value) {
            final year = int.tryParse(value?.trim() ?? '');
            if (year == null || year < 1900 || year > 2030) {
              return 'Année invalide (1900 - 2030).';
            }
            return null;
          },
        ),
      ],
    );
  }

  // =========================================================================
  // ONGLET 3 : ENCODAGE & PUBLICATION
  // =========================================================================
  Widget _buildEncodingQueueTab(BuildContext context) {
    final pad = Responsive.horizontalPadding(context);

    final filtered = _projects.where((p) {
      return switch (_queueFilter) {
        'En encodage' => p.status == _EncodingStatus.encoding,
        'Prêt à publier' => p.status == _EncodingStatus.ready,
        'Publié' => p.status == _EncodingStatus.published,
        _ => true,
      };
    }).toList();

    const filters = ['Tous', 'En encodage', 'Prêt à publier', 'Publié'];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Filtres de statut
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: filters.map((f) {
                  final selected = _queueFilter == f;
                  return ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    selectedColor: AppTheme.primaryRed,
                    backgroundColor: AppTheme.surface,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppTheme.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) => setState(() => _queueFilter = f),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.movie_filter_outlined,
                        color: AppTheme.textMuted,
                        size: 40,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Aucun projet dans cette catégorie.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...filtered.map(
                  (project) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildProjectEncodingCard(project),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectEncodingCard(_CreatorProject project) {
    final isEncoding = project.status == _EncodingStatus.encoding;
    final isPublished = project.status == _EncodingStatus.published;
    final pct = (project.progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEncoding
              ? AppTheme.gold.withValues(alpha: 0.45)
              : (isPublished
                  ? AppTheme.success.withValues(alpha: 0.35)
                  : AppTheme.divider),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: project.status.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconForType(project.type),
                  color: project.status.color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            project.title,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: project.status.color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            project.status.label,
                            style: TextStyle(
                              color: project.status.color,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${project.id} • ${project.type} • ${project.year} • ${project.language} • Droits : ${project.territorialRights}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      project.sourceUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            project.synopsis,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 14),

          // Barre de progression d'encodage
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEncoding
                    ? 'Transcodage adaptatif HLS 1080p / AAC...'
                    : 'Package HLS 1080p vérifié et prêt',
                style: TextStyle(
                  color: isEncoding ? AppTheme.gold : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$pct %',
                style: TextStyle(
                  color: project.status.color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: project.progress,
              minHeight: 7,
              backgroundColor: AppTheme.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(project.status.color),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.divider, height: 1),
          const SizedBox(height: 8),

          // Interrupteur Publier / Dépublier
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isEncoding
                      ? 'Publication disponible dès la fin de l\'encodage'
                      : (isPublished
                          ? 'Visible par les abonnés (${_formatNumber(project.views)} vues)'
                          : 'Prêt pour diffusion sur le catalogue WaveFlix'),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isPublished ? 'Dépublier' : 'Publier',
                    style: TextStyle(
                      color: isEncoding
                          ? AppTheme.textMuted
                          : (isPublished
                              ? AppTheme.success
                              : AppTheme.textPrimary),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Switch(
                    value: isPublished,
                    activeThumbColor: AppTheme.success,
                    onChanged: isEncoding
                        ? null
                        : (val) => _togglePublish(project, val),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // ONGLET 4 : DROITS & REVENUS
  // =========================================================================
  Widget _buildRightsAndRevenueTab(BuildContext context) {
    final pad = Responsive.horizontalPadding(context);
    final isWide = !Responsive.isMobile(context);

    final activeTerritories =
        _territoryMatrix.where((t) => t.enabled).length;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Matrice des droits territoriaux
              Container(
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
                          Icons.public_rounded,
                          color: AppTheme.accentPurple,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Matrice des droits territoriaux',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.success.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$activeTerritories / ${_territoryMatrix.length} zones actives',
                            style: const TextStyle(
                              color: AppTheme.success,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < _territoryMatrix.length; i++) ...[
                      if (i > 0)
                        const Divider(color: AppTheme.divider, height: 20),
                      _buildTerritoryRow(_territoryMatrix[i]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // DRM / Watermark + Revenus GeniusPay
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildDrmPolicyCard()),
                    const SizedBox(width: 16),
                    Expanded(child: _buildGeniusPayPayoutCard()),
                  ],
                )
              else ...[
                _buildDrmPolicyCard(),
                const SizedBox(height: 18),
                _buildGeniusPayPayoutCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTerritoryRow(_TerritoryRight item) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    item.region,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.audienceSharePct} % audience',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${item.licenseType} • ${item.countriesHint}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'CPM moyen : ${_formatNumber(item.cpmFcfa)} FCFA / 1 000 vues',
                style: const TextStyle(
                  color: AppTheme.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: item.enabled,
          activeThumbColor: AppTheme.success,
          onChanged: (val) => setState(() => item.enabled = val),
        ),
      ],
    );
  }

  Widget _buildDrmPolicyCard() {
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
          const Row(
            children: [
              Icon(Icons.lock_rounded, color: AppTheme.primaryRed),
              SizedBox(width: 8),
              Text(
                'Protection DRM & Filigrane',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.primaryRed,
            title: const Text(
              'DRM Widevine & FairPlay',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Chiffrement matériel des flux HLS/DASH contre la capture d\'écran.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            value: _drmWidevineFairPlay,
            onChanged: (v) => setState(() => _drmWidevineFairPlay = v),
          ),
          const Divider(color: AppTheme.divider, height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.primaryRed,
            title: const Text(
              'Filigrane dynamique (Watermark)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Incrustation invisible de l\'identifiant de session pour le traçage anti-piratage.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            value: _dynamicWatermark,
            onChanged: (v) => setState(() => _dynamicWatermark = v),
          ),
          const Divider(color: AppTheme.divider, height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.primaryRed,
            title: const Text(
              'Filtrage géo-IP & anti-VPN',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Applique strictement votre matrice de droits territoriaux.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            value: _antiVpnGeoFence,
            onChanged: (v) => setState(() => _antiVpnGeoFence = v),
          ),
          const Divider(color: AppTheme.divider, height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.primaryRed,
            title: const Text(
              'Autoriser le hors-ligne chiffré',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Permet aux abonnés de télécharger vos œuvres avec expiration 30 jours.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            value: _encryptedOfflineDownload,
            onChanged: (v) => setState(() => _encryptedOfflineDownload = v),
          ),
        ],
      ),
    );
  }

  Widget _buildGeniusPayPayoutCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_rounded,
                  color: AppTheme.gold),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Revenus & Versements GeniusPay',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'XOF / FCFA',
                  style: TextStyle(
                    color: AppTheme.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Solde disponible pour versement',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatNumber(_availablePayoutFcfa)} FCFA',
                  style: const TextStyle(
                    color: AppTheme.success,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'En cours de consolidation',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${_formatNumber(_pendingPayoutFcfa)} FCFA',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total cumulé (part créateur 70 %)',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${_formatNumber(_totalRevenueFcfa)} FCFA',
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _PayoutInfoLine(
            icon: Icons.smartphone_rounded,
            label: 'Canal actif',
            value: 'GeniusPay • Wave / Orange / MTN Money',
          ),
          const SizedBox(height: 8),
          const _PayoutInfoLine(
            icon: Icons.event_repeat_rounded,
            label: 'Seuil & cadence',
            value: '25 000 FCFA min. • Versement sous 48 h',
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor:
                    _payoutRequested ? AppTheme.success : AppTheme.primaryRed,
                foregroundColor:
                    _payoutRequested ? Colors.black : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _payoutRequested ? null : _requestGeniusPayPayout,
              icon: Icon(
                _payoutRequested
                    ? Icons.check_circle_rounded
                    : Icons.send_rounded,
              ),
              label: Text(
                _payoutRequested
                    ? 'Versement GeniusPay programmé'
                    : 'Demander un versement GeniusPay',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _StudioKpiCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String value;
  final String label;
  final String trend;

  const _StudioKpiCard({
    required this.icon,
    required this.accent,
    required this.value,
    required this.label,
    required this.trend,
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
              Flexible(
                child: Text(
                  trend,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 3),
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

class _PerformanceBarRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String valueLabel;
  final double fraction;
  final Color color;

  const _PerformanceBarRow({
    required this.title,
    this.subtitle,
    required this.valueLabel,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              valueLabel,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11.5,
            ),
          ),
        ],
        const SizedBox(height: 7),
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
                widthFactor: fraction.clamp(0.03, 1.0),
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

class _PayoutInfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _PayoutInfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.textMuted, size: 16),
        const SizedBox(width: 8),
        Text(
          '$label : ',
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 12,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

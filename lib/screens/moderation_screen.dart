import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import '../widgets/vybe_components.dart';

enum ReportStatus {
  pending,
  resolved,
  rejected;

  String get labelFr {
    switch (this) {
      case ReportStatus.pending:
        return 'En attente';
      case ReportStatus.resolved:
        return 'Résolu';
      case ReportStatus.rejected:
        return 'Rejeté';
    }
  }

  Color get color {
    switch (this) {
      case ReportStatus.pending:
        return AppTheme.gold;
      case ReportStatus.resolved:
        return AppTheme.success;
      case ReportStatus.rejected:
        return AppTheme.actionCoral;
    }
  }
}

enum AuditSeverity {
  critical,
  high,
  normal,
  info;

  String get labelFr {
    switch (this) {
      case AuditSeverity.critical:
        return 'Critique';
      case AuditSeverity.high:
        return 'Élevée';
      case AuditSeverity.normal:
        return 'Normale';
      case AuditSeverity.info:
        return 'Info';
    }
  }

  Color get color {
    switch (this) {
      case AuditSeverity.critical:
        return AppTheme.actionCoral;
      case AuditSeverity.high:
        return AppTheme.actionOrange;
      case AuditSeverity.normal:
        return AppTheme.primaryPurple;
      case AuditSeverity.info:
        return AppTheme.success;
    }
  }
}

class ContentReportItem {
  final String id;
  final String contentTitle;
  final String contentType;
  final String category;
  final String reason;
  final String reportedBy;
  final DateTime reportedAt;
  final ReportStatus status;
  final bool contentHidden;
  final String? resolvedBy;

  const ContentReportItem({
    required this.id,
    required this.contentTitle,
    required this.contentType,
    required this.category,
    required this.reason,
    required this.reportedBy,
    required this.reportedAt,
    required this.status,
    this.contentHidden = false,
    this.resolvedBy,
  });

  ContentReportItem copyWith({
    ReportStatus? status,
    bool? contentHidden,
    String? resolvedBy,
  }) {
    return ContentReportItem(
      id: id,
      contentTitle: contentTitle,
      contentType: contentType,
      category: category,
      reason: reason,
      reportedBy: reportedBy,
      reportedAt: reportedAt,
      status: status ?? this.status,
      contentHidden: contentHidden ?? this.contentHidden,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'contentTitle': contentTitle,
        'contentType': contentType,
        'category': category,
        'reason': reason,
        'reportedBy': reportedBy,
        'reportedAt': reportedAt.toIso8601String(),
        'status': status.name,
        'contentHidden': contentHidden,
        'resolvedBy': resolvedBy,
      };

  factory ContentReportItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? '').toString();
    return ContentReportItem(
      id: (json['id'] ?? '').toString(),
      contentTitle: (json['contentTitle'] ?? 'Contenu inconnu').toString(),
      contentType: (json['contentType'] ?? 'Film').toString(),
      category: (json['category'] ?? 'Signalement').toString(),
      reason: (json['reason'] ?? '').toString(),
      reportedBy: (json['reportedBy'] ?? 'utilisateur@vybe.app').toString(),
      reportedAt:
          DateTime.tryParse((json['reportedAt'] ?? '').toString()) ??
              DateTime.now(),
      status: ReportStatus.values.firstWhere(
        (s) => s.name == rawStatus,
        orElse: () => ReportStatus.pending,
      ),
      contentHidden: json['contentHidden'] == true,
      resolvedBy: json['resolvedBy']?.toString(),
    );
  }
}

class PartnerLicenseItem {
  final String id;
  final String studioName;
  final String rightsScope;
  final List<String> territories;
  final int catalogTitlesCount;
  final DateTime expiresAt;
  final bool isActive;

  const PartnerLicenseItem({
    required this.id,
    required this.studioName,
    required this.rightsScope,
    required this.territories,
    required this.catalogTitlesCount,
    required this.expiresAt,
    required this.isActive,
  });

  bool get isExpiringSoon =>
      expiresAt.difference(DateTime.now()).inDays <= 60;

  PartnerLicenseItem copyWith({bool? isActive}) {
    return PartnerLicenseItem(
      id: id,
      studioName: studioName,
      rightsScope: rightsScope,
      territories: territories,
      catalogTitlesCount: catalogTitlesCount,
      expiresAt: expiresAt,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'studioName': studioName,
        'rightsScope': rightsScope,
        'territories': territories,
        'catalogTitlesCount': catalogTitlesCount,
        'expiresAt': expiresAt.toIso8601String(),
        'isActive': isActive,
      };

  factory PartnerLicenseItem.fromJson(Map<String, dynamic> json) {
    final rawTerritories = json['territories'];
    return PartnerLicenseItem(
      id: (json['id'] ?? '').toString(),
      studioName: (json['studioName'] ?? 'Studio partenaire').toString(),
      rightsScope: (json['rightsScope'] ?? 'SVOD / TVOD').toString(),
      territories: rawTerritories is List
          ? rawTerritories.map((e) => e.toString()).toList()
          : const ['International'],
      catalogTitlesCount: json['catalogTitlesCount'] is num
          ? (json['catalogTitlesCount'] as num).toInt()
          : 0,
      expiresAt:
          DateTime.tryParse((json['expiresAt'] ?? '').toString()) ??
              DateTime.now().add(const Duration(days: 180)),
      isActive: json['isActive'] != false,
    );
  }
}

class AuditLogEntry {
  final String id;
  final String actor;
  final String action;
  final String target;
  final AuditSeverity severity;
  final DateTime timestamp;
  final String? details;

  const AuditLogEntry({
    required this.id,
    required this.actor,
    required this.action,
    required this.target,
    required this.severity,
    required this.timestamp,
    this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actor': actor,
        'action': action,
        'target': target,
        'severity': severity.name,
        'timestamp': timestamp.toIso8601String(),
        'details': details,
      };

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    final rawSev = (json['severity'] ?? '').toString();
    return AuditLogEntry(
      id: (json['id'] ?? '').toString(),
      actor: (json['actor'] ?? 'systeme@vybe.app').toString(),
      action: (json['action'] ?? '').toString(),
      target: (json['target'] ?? '').toString(),
      severity: AuditSeverity.values.firstWhere(
        (s) => s.name == rawSev,
        orElse: () => AuditSeverity.normal,
      ),
      timestamp:
          DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
              DateTime.now(),
      details: json['details']?.toString(),
    );
  }
}

/// Écran VYBE **Espace Modération, Partenaires & Licences et Journal d'audit**.
class ModerationScreen extends StatefulWidget {
  const ModerationScreen({super.key});

  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<ModerationScreen>
    with SingleTickerProviderStateMixin {
  static const String _reportsKey = 'vybe_moderation_reports_v1';
  static const String _licensesKey = 'vybe_partner_licenses_v1';
  static const String _auditKey = 'vybe_audit_log_v1';

  late final TabController _tabController;

  List<ContentReportItem> _reports = const [];
  List<PartnerLicenseItem> _licenses = const [];
  List<AuditLogEntry> _auditEntries = const [];

  bool _loading = true;
  ReportStatus? _statusFilter;
  String _territoryFilter = 'Tous';
  AuditSeverity? _severityFilter;
  String _auditQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _actorEmail(AccountState account) {
    final email = account.userEmail.trim();
    return email.isNotEmpty ? email : 'moderateur@vybe.africa';
  }

  Future<void> _initData() async {
    if (!mounted) return;
    final appState = context.read<AppState>();
    final catalogTitles = appState.allMedia.map((m) => m.title).toList();
    final prefs = await SharedPreferences.getInstance();

    List<ContentReportItem>? loadedReports;
    List<PartnerLicenseItem>? loadedLicenses;
    List<AuditLogEntry>? loadedAudit;

    try {
      final rawReports = prefs.getString(_reportsKey);
      if (rawReports != null && rawReports.isNotEmpty) {
        final decoded = jsonDecode(rawReports);
        if (decoded is List) {
          loadedReports = decoded
              .whereType<Map>()
              .map(
                (e) => ContentReportItem.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList();
        }
      }
    } catch (_) {}

    try {
      final rawLicenses = prefs.getString(_licensesKey);
      if (rawLicenses != null && rawLicenses.isNotEmpty) {
        final decoded = jsonDecode(rawLicenses);
        if (decoded is List) {
          loadedLicenses = decoded
              .whereType<Map>()
              .map(
                (e) => PartnerLicenseItem.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList();
        }
      }
    } catch (_) {}

    try {
      final rawAudit = prefs.getString(_auditKey);
      if (rawAudit != null && rawAudit.isNotEmpty) {
        final decoded = jsonDecode(rawAudit);
        if (decoded is List) {
          loadedAudit = decoded
              .whereType<Map>()
              .map(
                (e) => AuditLogEntry.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList();
        }
      }
    } catch (_) {}

    final reports = loadedReports ?? _seedReports(catalogTitles);
    final licenses = loadedLicenses ?? _seedLicenses();
    final audit = loadedAudit ?? _seedAuditLog();

    if (!mounted) return;
    setState(() {
      _reports = reports;
      _licenses = licenses;
      _auditEntries = audit;
      _loading = false;
    });
  }

  Future<void> _persistAll() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(
        _reportsKey,
        jsonEncode(_reports.map((r) => r.toJson()).toList()),
      ),
      prefs.setString(
        _licensesKey,
        jsonEncode(_licenses.map((l) => l.toJson()).toList()),
      ),
      prefs.setString(
        _auditKey,
        jsonEncode(_auditEntries.map((a) => a.toJson()).toList()),
      ),
    ]);
  }

  void _appendAudit({
    required String actor,
    required String action,
    required String target,
    required AuditSeverity severity,
    String? details,
  }) {
    final entry = AuditLogEntry(
      id: 'AUD-${DateTime.now().millisecondsSinceEpoch}',
      actor: actor,
      action: action,
      target: target,
      severity: severity,
      timestamp: DateTime.now(),
      details: details,
    );
    _auditEntries = [entry, ..._auditEntries];
  }

  Future<void> _handleReportDecision({
    required ContentReportItem report,
    required bool approveAndHide,
    required AccountState account,
  }) async {
    final actor = _actorEmail(account);
    final updatedStatus =
        approveAndHide ? ReportStatus.resolved : ReportStatus.rejected;

    setState(() {
      _reports = _reports
          .map(
            (item) => item.id == report.id
                ? item.copyWith(
                    status: updatedStatus,
                    contentHidden: approveAndHide,
                    resolvedBy: actor,
                  )
                : item,
          )
          .toList();

      _appendAudit(
        actor: actor,
        action: approveAndHide
            ? 'Signalement approuvé — Contenu masqué'
            : 'Signalement rejeté',
        target: '${report.contentTitle} (${report.id})',
        severity: approveAndHide ? AuditSeverity.high : AuditSeverity.normal,
        details: approveAndHide
            ? 'Motif confirmé : ${report.category}. Flux suspendu du catalogue public.'
            : 'Signalement classé sans suite après vérification éditoriale.',
      );
    });

    await _persistAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          approveAndHide
              ? '« ${report.contentTitle} » masqué et consigné au journal d\'audit.'
              : 'Signalement ${report.id} rejeté et consigné au journal d\'audit.',
        ),
      ),
    );
  }

  Future<void> _toggleLicenseStatus({
    required PartnerLicenseItem license,
    required bool active,
    required AccountState account,
  }) async {
    final actor = _actorEmail(account);

    setState(() {
      _licenses = _licenses
          .map(
            (l) => l.id == license.id ? l.copyWith(isActive: active) : l,
          )
          .toList();

      _appendAudit(
        actor: actor,
        action: active ? 'Licence partenaire réactivée' : 'Licence partenaire suspendue',
        target: '${license.studioName} (${license.id})',
        severity: active ? AuditSeverity.info : AuditSeverity.critical,
        details:
            'Territoires : ${license.territories.join(', ')} • ${license.catalogTitlesCount} titres.',
      );
    });

    await _persistAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          active
              ? 'Licence « ${license.studioName} » activée (audit mis à jour).'
              : 'Licence « ${license.studioName} » suspendue (audit mis à jour).',
        ),
      ),
    );
  }

  List<ContentReportItem> _seedReports(List<String> catalogTitles) {
    final now = DateTime.now();
    String pick(int idx, String fallback) =>
        idx < catalogTitles.length ? catalogTitles[idx] : fallback;

    return [
      ContentReportItem(
        id: 'SIG-2041',
        contentTitle: pick(0, 'Tears of Steel'),
        contentType: 'Film',
        category: 'Droits territoriaux',
        reason:
            'Fenêtre de diffusion signalée hors zone autorisée sur un nœud Afrique Centrale.',
        reportedBy: 'conformite@studio-partner.ci',
        reportedAt: now.subtract(const Duration(hours: 2)),
        status: ReportStatus.pending,
      ),
      ContentReportItem(
        id: 'SIG-2040',
        contentTitle: pick(1, 'Sintel — Édition 4K'),
        contentType: 'Film',
        category: 'Classification d’âge',
        reason:
            'Scène intense non signalée sur le profil Enfants (7+) ; révision 13+ demandée.',
        reportedBy: 'parent.dakar@gmail.com',
        reportedAt: now.subtract(const Duration(hours: 5)),
        status: ReportStatus.pending,
      ),
      ContentReportItem(
        id: 'SIG-2039',
        contentTitle: pick(2, 'Chroniques d’Abidjan'),
        contentType: 'Série',
        category: 'Qualité / Sous-titres',
        reason:
            'Désynchronisation des sous-titres FR de +4 secondes sur l’épisode 2.',
        reportedBy: 'koffi.marc@orange.ci',
        reportedAt: now.subtract(const Duration(hours: 14)),
        status: ReportStatus.pending,
      ),
      ContentReportItem(
        id: 'SIG-2036',
        contentTitle: pick(3, 'Horizons Parallèles'),
        contentType: 'Anime',
        category: 'Contenu inapproprié',
        reason:
            'Métadonnées promotionnelles contenant un spoiler majeur dans le synopsis.',
        reportedBy: 'amina.diallo@wave.sn',
        reportedAt: now.subtract(const Duration(days: 1, hours: 3)),
        status: ReportStatus.resolved,
        contentHidden: true,
        resolvedBy: AccountState.superAdminEmail,
      ),
      ContentReportItem(
        id: 'SIG-2032',
        contentTitle: pick(4, 'Les Nuits de Kinshasa'),
        contentType: 'Film',
        category: 'Doublon catalogue',
        reason:
            'Signalement automatique de doublon vérifié : édition Director’s Cut distincte.',
        reportedBy: 'bot-integrity@vybe.africa',
        reportedAt: now.subtract(const Duration(days: 2)),
        status: ReportStatus.rejected,
        resolvedBy: AccountState.superAdminEmail,
      ),
    ];
  }

  List<PartnerLicenseItem> _seedLicenses() {
    final now = DateTime.now();
    return [
      PartnerLicenseItem(
        id: 'LIC-WA-104',
        studioName: 'Marodi TV & Studios Dakar',
        rightsScope: 'SVOD + TVOD 48h',
        territories: const ['Afrique de l\'Ouest', 'International'],
        catalogTitlesCount: 42,
        expiresAt: now.add(const Duration(days: 245)),
        isActive: true,
      ),
      PartnerLicenseItem(
        id: 'LIC-CA-219',
        studioName: 'Canal+ Afrique / Studio+',
        rightsScope: 'SVOD Exclusif',
        territories: const ['Afrique de l\'Ouest', 'Afrique Centrale'],
        catalogTitlesCount: 68,
        expiresAt: now.add(const Duration(days: 38)),
        isActive: true,
      ),
      PartnerLicenseItem(
        id: 'LIC-INT-308',
        studioName: 'Pathé Films Distribution',
        rightsScope: 'TVOD + EST (Achat permanent)',
        territories: const ['Afrique de l\'Ouest', 'Afrique Centrale', 'International'],
        catalogTitlesCount: 54,
        expiresAt: now.add(const Duration(days: 190)),
        isActive: true,
      ),
      PartnerLicenseItem(
        id: 'LIC-WA-412',
        studioName: 'Nollywood Global Rights',
        rightsScope: 'SVOD + TVOD 48h',
        territories: const ['Afrique de l\'Ouest', 'Afrique Centrale'],
        catalogTitlesCount: 95,
        expiresAt: now.add(const Duration(days: 120)),
        isActive: true,
      ),
      PartnerLicenseItem(
        id: 'LIC-INT-501',
        studioName: 'Toho / Aniplex Europe & Africa',
        rightsScope: 'SVOD + Simulcast VOSTFR',
        territories: const ['International'],
        catalogTitlesCount: 31,
        expiresAt: now.add(const Duration(days: 22)),
        isActive: false,
      ),
    ];
  }

  List<AuditLogEntry> _seedAuditLog() {
    final now = DateTime.now();
    return [
      AuditLogEntry(
        id: 'AUD-1003',
        actor: AccountState.superAdminEmail,
        action: 'Signalement approuvé — Contenu masqué',
        target: 'Horizons Parallèles (SIG-2036)',
        severity: AuditSeverity.high,
        timestamp: now.subtract(const Duration(hours: 20)),
        details: 'Synopsis corrigé avant remise en ligne.',
      ),
      AuditLogEntry(
        id: 'AUD-1002',
        actor: AccountState.superAdminEmail,
        action: 'Licence partenaire suspendue',
        target: 'Toho / Aniplex Europe & Africa (LIC-INT-501)',
        severity: AuditSeverity.critical,
        timestamp: now.subtract(const Duration(days: 1, hours: 6)),
        details: 'Renouvellement de fenêtre territoriale en cours.',
      ),
      AuditLogEntry(
        id: 'AUD-1001',
        actor: AccountState.superAdminEmail,
        action: 'Vérification conformité catalogue VOD',
        target: 'Catalogue Afrique de l\'Ouest & Centrale',
        severity: AuditSeverity.info,
        timestamp: now.subtract(const Duration(days: 2, hours: 4)),
        details: 'Contrôle automatique des flux MP4/HLS et droits DRM.',
      ),
    ];
  }

  String _formatTimestamp(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} • $h:$min';
  }

  String _formatDateOnly(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.background : AppTheme.lightBackground;
    final surfaceColor = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final elevatedColor =
        isDark ? AppTheme.surfaceElevated : AppTheme.lightSurfaceElevated;
    final textPrimary =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final textMuted = isDark ? AppTheme.textMuted : AppTheme.lightTextMuted;
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    final pendingReportsCount =
        _reports.where((r) => r.status == ReportStatus.pending).length;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.shield_rounded,
                  color: AppTheme.primaryPurple,
                  size: 21,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Espace Modération & Licences',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              'Opérateur : ${_actorEmail(account)} • ${appState.allMedia.length} titres au catalogue',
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
          isScrollable: Responsive.isMobile(context),
          indicatorColor: AppTheme.primaryPurple,
          indicatorWeight: 3,
          labelColor: textPrimary,
          unselectedLabelColor: textMuted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Signalements'),
                  if (pendingReportsCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.actionCoral,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$pendingReportsCount',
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
            const Tab(text: 'Partenaires & Licences'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Journal d\'audit'),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPurple.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_auditEntries.length}',
                      style: const TextStyle(
                        color: AppTheme.primaryPurple,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryPurple),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildReportsTab(
                  context: context,
                  account: account,
                  surfaceColor: surfaceColor,
                  elevatedColor: elevatedColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  textMuted: textMuted,
                  dividerColor: dividerColor,
                ),
                _buildPartnersTab(
                  context: context,
                  account: account,
                  surfaceColor: surfaceColor,
                  elevatedColor: elevatedColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  textMuted: textMuted,
                  dividerColor: dividerColor,
                ),
                _buildAuditTab(
                  context: context,
                  surfaceColor: surfaceColor,
                  elevatedColor: elevatedColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  textMuted: textMuted,
                  dividerColor: dividerColor,
                ),
              ],
            ),
    );
  }

  // ── Onglet 1 : Signalements ───────────────────────────────────────────────

  Widget _buildReportsTab({
    required BuildContext context,
    required AccountState account,
    required Color surfaceColor,
    required Color elevatedColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color dividerColor,
  }) {
    final pad = Responsive.horizontalPadding(context);
    final pendingCount =
        _reports.where((r) => r.status == ReportStatus.pending).length;
    final resolvedCount =
        _reports.where((r) => r.status == ReportStatus.resolved).length;
    final rejectedCount =
        _reports.where((r) => r.status == ReportStatus.rejected).length;

    final visibleReports = _statusFilter == null
        ? _reports
        : _reports.where((r) => r.status == _statusFilter).toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      children: [
        // Compteurs de modération
        Row(
          children: [
            Expanded(
              child: _ModerationMetricCard(
                label: 'En attente',
                value: '$pendingCount',
                color: AppTheme.gold,
                surfaceColor: surfaceColor,
                dividerColor: dividerColor,
                textMuted: textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModerationMetricCard(
                label: 'Résolus',
                value: '$resolvedCount',
                color: AppTheme.success,
                surfaceColor: surfaceColor,
                dividerColor: dividerColor,
                textMuted: textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModerationMetricCard(
                label: 'Rejetés',
                value: '$rejectedCount',
                color: AppTheme.actionCoral,
                surfaceColor: surfaceColor,
                dividerColor: dividerColor,
                textMuted: textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Filtres de statut
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: Text('Tous (${_reports.length})'),
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
                selectedColor: AppTheme.primaryPurple,
                labelStyle: TextStyle(
                  color: _statusFilter == null ? Colors.white : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              ...ReportStatus.values.map(
                (status) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(status.labelFr),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                    selectedColor: AppTheme.primaryPurple,
                    labelStyle: TextStyle(
                      color: _statusFilter == status ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (visibleReports.isEmpty)
          const VybeEmptyState(
            icon: Icons.verified_user_rounded,
            title: 'Aucun signalement dans cette catégorie',
            subtitle:
                'Tous les contenus correspondant à ce filtre ont déjà été traités.',
          )
        else
          ...visibleReports.map(
            (report) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: report.status == ReportStatus.pending
                      ? AppTheme.gold.withValues(alpha: 0.45)
                      : dividerColor,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _StatusBadge(
                        label: report.status.labelFr,
                        color: report.status.color,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: elevatedColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          report.category,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        report.id,
                        style: TextStyle(
                          color: textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          report.contentTitle,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (report.contentHidden)
                        const _StatusBadge(
                          label: 'MASQUÉ',
                          color: AppTheme.actionCoral,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    report.reason,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Signalé par ${report.reportedBy} • ${_formatTimestamp(report.reportedAt)}',
                    style: TextStyle(color: textMuted, fontSize: 11.5),
                  ),
                  if (report.resolvedBy != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Traité par : ${report.resolvedBy}',
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (report.status == ReportStatus.pending)
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _handleReportDecision(
                              report: report,
                              approveAndHide: true,
                              account: account,
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.actionCoral,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.visibility_off_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Approuver / Masquer',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _handleReportDecision(
                              report: report,
                              approveAndHide: false,
                              account: account,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textPrimary,
                              side: BorderSide(color: dividerColor),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.close_rounded, size: 18),
                            label: const Text(
                              'Rejeter',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _tabController.animateTo(2),
                        icon: const Icon(
                          Icons.history_rounded,
                          size: 17,
                          color: AppTheme.primaryPurple,
                        ),
                        label: const Text(
                          'Voir dans le Journal d\'audit',
                          style: TextStyle(
                            color: AppTheme.primaryPurple,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ── Onglet 2 : Partenaires & Licences ─────────────────────────────────────

  Widget _buildPartnersTab({
    required BuildContext context,
    required AccountState account,
    required Color surfaceColor,
    required Color elevatedColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color dividerColor,
  }) {
    final pad = Responsive.horizontalPadding(context);
    const territories = [
      'Tous',
      'Afrique de l\'Ouest',
      'Afrique Centrale',
      'International',
    ];

    final filteredLicenses = _territoryFilter == 'Tous'
        ? _licenses
        : _licenses
            .where((l) => l.territories.contains(_territoryFilter))
            .toList();

    final activeCount = _licenses.where((l) => l.isActive).length;
    final expiringCount = _licenses.where((l) => l.isExpiringSoon).length;
    final totalTitles =
        _licenses.fold<int>(0, (sum, l) => sum + l.catalogTitlesCount);

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: _ModerationMetricCard(
                label: 'Licences actives',
                value: '$activeCount / ${_licenses.length}',
                color: AppTheme.success,
                surfaceColor: surfaceColor,
                dividerColor: dividerColor,
                textMuted: textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModerationMetricCard(
                label: 'Échéance < 60j',
                value: '$expiringCount',
                color: AppTheme.gold,
                surfaceColor: surfaceColor,
                dividerColor: dividerColor,
                textMuted: textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModerationMetricCard(
                label: 'Titres sous licence',
                value: '$totalTitles',
                color: AppTheme.primaryPurple,
                surfaceColor: surfaceColor,
                dividerColor: dividerColor,
                textMuted: textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: territories
                .map(
                  (territory) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(territory),
                      selected: _territoryFilter == territory,
                      onSelected: (_) =>
                          setState(() => _territoryFilter = territory),
                      selectedColor: AppTheme.primaryPurple,
                      labelStyle: TextStyle(
                        color:
                            _territoryFilter == territory ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 14),
        if (Responsive.isDesktop(context))
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: dividerColor),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                dataRowMinHeight: 56,
                dataRowMaxHeight: 74,
                headingTextStyle: TextStyle(
                  color: textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                dataTextStyle: TextStyle(
                  color: textPrimary,
                  fontSize: 13,
                ),
                columns: const [
                  DataColumn(label: Text('Studio / Partenaire')),
                  DataColumn(label: Text('Droits')),
                  DataColumn(label: Text('Fenêtres territoriales')),
                  DataColumn(label: Text('Expiration')),
                  DataColumn(label: Text('Statut')),
                ],
                rows: filteredLicenses.map((license) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              license.studioName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${license.id} • ${license.catalogTitlesCount} titres',
                              style: TextStyle(color: textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      DataCell(Text(license.rightsScope)),
                      DataCell(
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: license.territories
                              .map(
                                (t) => _TerritoryPill(
                                  label: t,
                                  bgColor: elevatedColor,
                                  textColor: textSecondary,
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      DataCell(
                        Text(
                          _formatDateOnly(license.expiresAt),
                          style: TextStyle(
                            color: license.isExpiringSoon
                                ? AppTheme.gold
                                : textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StatusBadge(
                              label: license.isActive ? 'Actif' : 'Suspendu',
                              color: license.isActive
                                  ? AppTheme.success
                                  : AppTheme.actionCoral,
                            ),
                            const SizedBox(width: 8),
                            Switch(
                              value: license.isActive,
                              onChanged: (v) => _toggleLicenseStatus(
                                license: license,
                                active: v,
                                account: account,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          )
        else
          ...filteredLicenses.map(
            (license) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: license.isActive
                      ? dividerColor
                      : AppTheme.actionCoral.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              license.studioName,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${license.id} • ${license.rightsScope} • ${license.catalogTitlesCount} titres',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: license.isActive,
                        onChanged: (v) => _toggleLicenseStatus(
                          license: license,
                          active: v,
                          account: account,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: license.territories
                        .map(
                          (t) => _TerritoryPill(
                            label: t,
                            bgColor: elevatedColor,
                            textColor: textSecondary,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.event_rounded,
                        size: 15,
                        color: license.isExpiringSoon
                            ? AppTheme.gold
                            : textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Expiration : ${_formatDateOnly(license.expiresAt)}'
                          '${license.isExpiringSoon ? ' (Renouvellement proche)' : ''}',
                          style: TextStyle(
                            color: license.isExpiringSoon
                                ? AppTheme.gold
                                : textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      _StatusBadge(
                        label: license.isActive ? 'Actif' : 'Suspendu',
                        color: license.isActive
                            ? AppTheme.success
                            : AppTheme.actionCoral,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ── Onglet 3 : Journal d'audit ────────────────────────────────────────────

  Widget _buildAuditTab({
    required BuildContext context,
    required Color surfaceColor,
    required Color elevatedColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color dividerColor,
  }) {
    final pad = Responsive.horizontalPadding(context);
    final q = _auditQuery.trim().toLowerCase();

    final visibleEntries = _auditEntries.where((entry) {
      if (_severityFilter != null && entry.severity != _severityFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return entry.actor.toLowerCase().contains(q) ||
          entry.action.toLowerCase().contains(q) ||
          entry.target.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      children: [
        TextField(
          onChanged: (v) => setState(() => _auditQuery = v),
          decoration: const InputDecoration(
            hintText: 'Filtrer par acteur, action ou cible...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: Text('Toutes (${_auditEntries.length})'),
                selected: _severityFilter == null,
                onSelected: (_) => setState(() => _severityFilter = null),
                selectedColor: AppTheme.primaryPurple,
                labelStyle: TextStyle(
                  color: _severityFilter == null ? Colors.white : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              ...AuditSeverity.values.map(
                (sev) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(sev.labelFr),
                    selected: _severityFilter == sev,
                    onSelected: (_) => setState(() => _severityFilter = sev),
                    selectedColor: sev.color,
                    labelStyle: TextStyle(
                      color: _severityFilter == sev ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (visibleEntries.isEmpty)
          const VybeEmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'Aucune entrée d\'audit',
            subtitle:
                'Les actions de modération et de gestion des licences apparaîtront ici en temps réel.',
          )
        else
          ...visibleEntries.map(
            (entry) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _StatusBadge(
                        label: entry.severity.labelFr.toUpperCase(),
                        color: entry.severity.color,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _formatTimestamp(entry.timestamp),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry.action,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.adjust_rounded,
                        size: 14,
                        color: textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Cible : ${entry.target}',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Acteur : ${entry.actor}',
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (entry.details != null && entry.details!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: elevatedColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        entry.details!,
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ModerationMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color surfaceColor;
  final Color dividerColor;
  final Color textMuted;

  const _ModerationMetricCard({
    required this.label,
    required this.value,
    required this.color,
    required this.surfaceColor,
    required this.dividerColor,
    required this.textMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _TerritoryPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _TerritoryPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.public_rounded, size: 12.5, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

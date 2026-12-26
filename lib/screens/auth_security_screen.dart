import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../providers/account_state.dart';
import '../providers/locale_state.dart';

class _LoginHistoryRecord {
  final String id;
  final String device;
  final String timestamp;
  final String ip;
  final String location;
  final String method;
  final bool isCurrent;

  const _LoginHistoryRecord({
    required this.id,
    required this.device,
    required this.timestamp,
    required this.ip,
    required this.location,
    required this.method,
    this.isCurrent = false,
  });

  factory _LoginHistoryRecord.fromJson(Map<String, dynamic> json) {
    return _LoginHistoryRecord(
      id: (json['id'] as String?) ?? '',
      device: (json['device'] as String?) ?? 'Appareil WaveFlix',
      timestamp: (json['timestamp'] as String?) ?? '',
      ip: (json['ip'] as String?) ?? '0.0.0.0',
      location: (json['location'] as String?) ?? '',
      method: (json['method'] as String?) ?? 'Email',
      isCurrent: (json['isCurrent'] as bool?) ?? false,
    );
  }
}

/// Écran Sécurité & Confidentialité du compte :
/// - AUTH-010 : Double authentification (2FA) persistée dans SharedPreferences
/// - AUTH-015 : Consentements confidentialité & personnalisation IA persistés
/// - AUTH-013 : Historique des connexions récentes (horodatage, appareil, IP/ville)
/// - AUTH-012 : Suppression du compte (Droit à l'effacement) avec confirmation explicite
class AuthSecurityScreen extends StatefulWidget {
  final VoidCallback? onAccountDeleted;

  const AuthSecurityScreen({
    super.key,
    this.onAccountDeleted,
  });

  @override
  State<AuthSecurityScreen> createState() => _AuthSecurityScreenState();
}

class _AuthSecurityScreenState extends State<AuthSecurityScreen> {
  static const String _k2faEnabled = 'wf_security_2fa_enabled';
  static const String _k2faMethod = 'wf_security_2fa_method';
  static const String _kConsentAi = 'wf_consent_ai_recommendations';
  static const String _kConsentAnalytics = 'wf_consent_analytics';
  static const String _kConsentMarketing = 'wf_consent_marketing';
  static const String _kLoginHistory = 'wf_login_history';

  static const List<_LoginHistoryRecord> _defaultHistory = [
    _LoginHistoryRecord(
      id: 'hist_1',
      device: 'Smartphone Android • WaveFlix Mobile',
      timestamp: "Aujourd'hui • 21:14",
      ip: '196.47.133.42',
      location: 'Abidjan, CI',
      method: 'SMS OTP',
      isCurrent: true,
    ),
    _LoginHistoryRecord(
      id: 'hist_2',
      device: 'Smart TV Salon • Android TV 4K',
      timestamp: 'Hier • 19:48',
      ip: '41.202.219.18',
      location: 'Dakar, SN',
      method: '2FA',
    ),
    _LoginHistoryRecord(
      id: 'hist_3',
      device: 'Chrome Desktop • Windows 11',
      timestamp: 'Il y a 3 jours • 14:22',
      ip: '82.64.112.90',
      location: 'Paris, FR',
      method: 'Email',
    ),
    _LoginHistoryRecord(
      id: 'hist_4',
      device: 'iPad Pro • Safari WebApp',
      timestamp: 'Il y a 6 jours • 09:05',
      ip: '154.72.168.74',
      location: 'Douala, CM',
      method: 'SMS OTP',
    ),
  ];

  bool _loading = true;
  bool _twoFactorEnabled = false;
  String _twoFactorMethod = 'sms';
  bool _allowAiRecommendations = true;
  bool _allowAnalytics = true;
  bool _allowMarketing = false;
  List<_LoginHistoryRecord> _history = _defaultHistory;

  @override
  void initState() {
    super.initState();
    _loadSecurityPreferences();
  }

  String _langCode(BuildContext context) {
    try {
      return context.watch<LocaleState>().langCode;
    } catch (_) {
      return AppStrings.defaultLanguage;
    }
  }

  String _langCodeRead(BuildContext context) {
    try {
      return context.read<LocaleState>().langCode;
    } catch (_) {
      return AppStrings.defaultLanguage;
    }
  }

  Future<void> _loadSecurityPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final twoFa = prefs.getBool(_k2faEnabled) ?? false;
      final method = prefs.getString(_k2faMethod) ?? 'sms';
      final ai = prefs.getBool(_kConsentAi) ?? true;
      final analytics = prefs.getBool(_kConsentAnalytics) ?? true;
      final marketing = prefs.getBool(_kConsentMarketing) ?? false;

      final savedHistoryRaw = prefs.getString(_kLoginHistory);
      List<_LoginHistoryRecord> mergedHistory = _defaultHistory;
      if (savedHistoryRaw != null && savedHistoryRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(savedHistoryRaw) as List<dynamic>;
          final parsed = decoded
              .whereType<Map<String, dynamic>>()
              .map(_LoginHistoryRecord.fromJson)
              .toList();
          if (parsed.isNotEmpty) {
            mergedHistory = [
              ...parsed,
              ..._defaultHistory.map(
                (item) => _LoginHistoryRecord(
                  id: item.id,
                  device: item.device,
                  timestamp: item.timestamp,
                  ip: item.ip,
                  location: item.location,
                  method: item.method,
                  isCurrent: false,
                ),
              ),
            ];
          }
        } catch (_) {
          mergedHistory = _defaultHistory;
        }
      }

      if (!mounted) return;
      setState(() {
        _twoFactorEnabled = twoFa;
        _twoFactorMethod = method;
        _allowAiRecommendations = ai;
        _allowAnalytics = analytics;
        _allowMarketing = marketing;
        _history = mergedHistory;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleTwoFactor(bool value) async {
    final lang = _langCodeRead(context);
    setState(() => _twoFactorEnabled = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_k2faEnabled, value);
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(
            value ? 'auth_2fa_enabled' : 'auth_2fa_disabled',
            lang,
          ),
        ),
      ),
    );
  }

  Future<void> _setTwoFactorMethod(String method) async {
    setState(() => _twoFactorMethod = method);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_k2faMethod, method);
    } catch (_) {}
  }

  Future<void> _setConsent(String key, bool value, VoidCallback apply) async {
    setState(apply);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  Future<void> _confirmAndDeleteAccount() async {
    final lang = _langCodeRead(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keyword = AppStrings.t('auth_delete_account_keyword', lang);
    final controller = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final canDelete =
                controller.text.trim().toUpperCase() == keyword.toUpperCase();
            return AlertDialog(
              backgroundColor:
                  isDark ? AppTheme.surface : AppTheme.lightSurface,
              icon: const Icon(
                Icons.warning_amber_rounded,
                color: AppTheme.actionCoral,
                size: 36,
              ),
              title: Text(
                AppStrings.t('auth_delete_account_confirm_title', lang),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.t('auth_delete_account_confirm_body', lang),
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.lightTextSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText:
                          AppStrings.t('auth_delete_account_type_hint', lang),
                      hintText: keyword,
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: Text(AppStrings.t('settings_cancel', lang)),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.actionCoral,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: canDelete
                      ? () => Navigator.of(dialogCtx).pop(true)
                      : null,
                  child: Text(AppStrings.t('auth_delete_account_cta', lang)),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (confirmed != true || !mounted) return;

    AccountState? account;
    try {
      account = context.read<AccountState>();
    } catch (_) {
      account = null;
    }

    if (account != null) {
      await account.signOut();
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('auth_account_deleted', lang)),
      ),
    );

    if (widget.onAccountDeleted != null) {
      widget.onAccountDeleted!();
    } else if (Navigator.canPop(context)) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = _langCode(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.background : AppTheme.lightBackground;

    AccountState? account;
    try {
      account = context.watch<AccountState>();
    } catch (_) {
      account = null;
    }
    final userIdentity = (account?.userEmail ?? '').isNotEmpty
        ? account!.userEmail
        : account?.activeProfile.name ?? 'WaveFlix';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(AppStrings.t('auth_security_title', lang)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryPurple),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.horizontalPadding(context),
                vertical: 16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSecurityHeader(lang, isDark, userIdentity),
                      const SizedBox(height: 16),
                      _buildTwoFactorSection(lang, isDark),
                      const SizedBox(height: 16),
                      _buildPrivacyConsentsSection(lang, isDark),
                      const SizedBox(height: 16),
                      _buildLoginHistorySection(lang, isDark),
                      const SizedBox(height: 16),
                      _buildDangerZoneSection(lang, isDark),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSecurityHeader(String lang, bool isDark, String identity) {
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF241B42), AppTheme.surface],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF1ECFF), AppTheme.lightSurface],
              ),
        border: Border.all(
          color: AppTheme.primaryPurple.withValues(alpha: isDark ? 0.45 : 0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        AppStrings.t('auth_security_banner_title', lang),
                        style: TextStyle(
                          color: titleColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (_twoFactorEnabled
                                ? AppTheme.success
                                : AppTheme.gold)
                            .withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        AppStrings.t(
                          _twoFactorEnabled
                              ? 'auth_2fa_badge_on'
                              : 'auth_2fa_badge_off',
                          lang,
                        ),
                        style: TextStyle(
                          color: _twoFactorEnabled
                              ? AppTheme.success
                              : AppTheme.gold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$identity • ${AppStrings.t('auth_security_banner_subtitle', lang)}',
                  style: TextStyle(
                    color: subColor,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoFactorSection(String lang, bool isDark) {
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return _SecuritySectionCard(
      title: AppStrings.t('auth_2fa_section', lang),
      isDark: isDark,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppTheme.primaryPurple.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.phonelink_lock_rounded,
              color: AppTheme.primaryPurple,
              size: 20,
            ),
          ),
          title: Text(
            AppStrings.t('auth_2fa_title', lang),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
          ),
          subtitle: Text(
            AppStrings.t('auth_2fa_subtitle', lang),
            style: TextStyle(color: subColor, fontSize: 12),
          ),
          value: _twoFactorEnabled,
          onChanged: _toggleTwoFactor,
        ),
        if (_twoFactorEnabled) ...[
          Divider(color: dividerColor),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(AppStrings.t('auth_2fa_method_sms', lang)),
                selected: _twoFactorMethod == 'sms',
                onSelected: (_) => _setTwoFactorMethod('sms'),
              ),
              ChoiceChip(
                label: Text(AppStrings.t('auth_2fa_method_app', lang)),
                selected: _twoFactorMethod == 'app',
                onSelected: (_) => _setTwoFactorMethod('app'),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildPrivacyConsentsSection(String lang, bool isDark) {
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return _SecuritySectionCard(
      title: AppStrings.t('auth_privacy_section', lang),
      isDark: isDark,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(
            Icons.auto_awesome_rounded,
            color: AppTheme.accentMagenta,
          ),
          title: Text(
            AppStrings.t('auth_privacy_ai', lang),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          subtitle: Text(
            AppStrings.t('auth_privacy_ai_subtitle', lang),
            style: TextStyle(color: subColor, fontSize: 12),
          ),
          value: _allowAiRecommendations,
          onChanged: (v) => _setConsent(
            _kConsentAi,
            v,
            () => _allowAiRecommendations = v,
          ),
        ),
        Divider(color: dividerColor),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(
            Icons.insights_rounded,
            color: AppTheme.primaryPurple,
          ),
          title: Text(
            AppStrings.t('auth_privacy_analytics', lang),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          subtitle: Text(
            AppStrings.t('auth_privacy_analytics_subtitle', lang),
            style: TextStyle(color: subColor, fontSize: 12),
          ),
          value: _allowAnalytics,
          onChanged: (v) => _setConsent(
            _kConsentAnalytics,
            v,
            () => _allowAnalytics = v,
          ),
        ),
        Divider(color: dividerColor),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(
            Icons.campaign_rounded,
            color: AppTheme.actionOrange,
          ),
          title: Text(
            AppStrings.t('auth_privacy_marketing', lang),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          subtitle: Text(
            AppStrings.t('auth_privacy_marketing_subtitle', lang),
            style: TextStyle(color: subColor, fontSize: 12),
          ),
          value: _allowMarketing,
          onChanged: (v) => _setConsent(
            _kConsentMarketing,
            v,
            () => _allowMarketing = v,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginHistorySection(String lang, bool isDark) {
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final mutedColor = isDark ? AppTheme.textMuted : AppTheme.lightTextMuted;
    final elevatedBg =
        isDark ? AppTheme.surfaceElevated : AppTheme.lightSurfaceElevated;
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    return _SecuritySectionCard(
      title: AppStrings.t('auth_login_history', lang),
      subtitle: AppStrings.t('auth_login_history_subtitle', lang),
      isDark: isDark,
      children: [
        const SizedBox(height: 8),
        ...List.generate(_history.length, (index) {
          final item = _history[index];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: elevatedBg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        _deviceIcon(item.device),
                        color: item.isCurrent
                            ? AppTheme.success
                            : AppTheme.primaryPurple,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.device,
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              if (item.isCurrent) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.success
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    AppStrings.t('auth_current_session', lang),
                                    style: const TextStyle(
                                      color: AppTheme.success,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.location} • IP ${item.ip}',
                            style: TextStyle(color: subColor, fontSize: 12),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.timestamp} • ${item.method}',
                            style: TextStyle(color: mutedColor, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (index < _history.length - 1) Divider(color: dividerColor),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildDangerZoneSection(String lang, bool isDark) {
    final surfaceColor = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.actionCoral.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.t('auth_danger_zone', lang).toUpperCase(),
            style: const TextStyle(
              color: AppTheme.actionCoral,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t('auth_delete_account_subtitle', lang),
            style: TextStyle(color: subColor, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.delete_forever_rounded),
              label: Text(AppStrings.t('auth_delete_account', lang)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.actionCoral,
                side: BorderSide(
                  color: AppTheme.actionCoral.withValues(alpha: 0.7),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _confirmAndDeleteAccount,
            ),
          ),
        ],
      ),
    );
  }

  IconData _deviceIcon(String device) {
    final lower = device.toLowerCase();
    if (lower.contains('tv')) return Icons.tv_rounded;
    if (lower.contains('ipad') || lower.contains('tablette')) {
      return Icons.tablet_mac_rounded;
    }
    if (lower.contains('chrome') ||
        lower.contains('windows') ||
        lower.contains('desktop')) {
      return Icons.laptop_windows_rounded;
    }
    return Icons.smartphone_rounded;
  }
}

class _SecuritySectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool isDark;
  final List<Widget> children;

  const _SecuritySectionCard({
    required this.title,
    this.subtitle,
    required this.isDark,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final borderColor = isDark ? AppTheme.divider : AppTheme.lightDivider;
    final mutedColor = isDark ? AppTheme.textMuted : AppTheme.lightTextMuted;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: mutedColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(color: subColor, fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../providers/account_state.dart';

class _ConnectedDevice {
  final String id;
  final String name;
  final String platform;
  final String lastActive;
  final String location;
  final IconData icon;
  final bool isCurrent;

  const _ConnectedDevice({
    required this.id,
    required this.name,
    required this.platform,
    required this.lastActive,
    required this.location,
    required this.icon,
    this.isCurrent = false,
  });
}

class _ViewingLogEntry {
  final String title;
  final String profileName;
  final String device;
  final String dateLabel;

  const _ViewingLogEntry({
    required this.title,
    required this.profileName,
    required this.device,
    required this.dateLabel,
  });
}

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  final Random _random = Random();

  List<_ConnectedDevice> _devices = const [
    _ConnectedDevice(
      id: 'dev_android',
      name: 'Smartphone Android',
      platform: 'WaveFlix Mobile v1.0',
      lastActive: 'Actif maintenant',
      location: 'Paris, France',
      icon: Icons.smartphone_rounded,
      isCurrent: true,
    ),
    _ConnectedDevice(
      id: 'dev_tv',
      name: 'Smart TV Salon',
      platform: 'Android TV • 4K HDR',
      lastActive: 'Aujourd’hui à 20:42',
      location: 'Paris, France',
      icon: Icons.tv_rounded,
    ),
    _ConnectedDevice(
      id: 'dev_ipad',
      name: 'Tablette iPad',
      platform: 'iPadOS • Safari WebApp',
      lastActive: 'Hier à 18:15',
      location: 'Lyon, France',
      icon: Icons.tablet_mac_rounded,
    ),
    _ConnectedDevice(
      id: 'dev_chrome',
      name: 'Chrome Windows',
      platform: 'Navigateur Desktop • 1080p',
      lastActive: 'Il y a 3 jours',
      location: 'Marseille, France',
      icon: Icons.laptop_windows_rounded,
    ),
  ];

  static const List<_ViewingLogEntry> _viewingHistory = [
    _ViewingLogEntry(
      title: 'Dune — Deuxième Partie',
      profileName: 'Principal',
      device: 'Smart TV Salon',
      dateLabel: 'Aujourd’hui • 20:42',
    ),
    _ViewingLogEntry(
      title: 'L’Ombre du Réseau — S02E04',
      profileName: 'Principal',
      device: 'Smartphone Android',
      dateLabel: 'Hier • 22:10',
    ),
    _ViewingLogEntry(
      title: 'Les Aventuriers de l’Étoile — S02E02',
      profileName: 'Enfants',
      device: 'Tablette iPad',
      dateLabel: 'Hier • 17:30',
    ),
    _ViewingLogEntry(
      title: 'Arc Shibuya — Épisode 8',
      profileName: 'Principal',
      device: 'Chrome Windows',
      dateLabel: 'Il y a 3 jours • 19:55',
    ),
  ];

  void _disconnectDevice(_ConnectedDevice device) {
    setState(() {
      _devices = _devices.where((d) => d.id != device.id).toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${device.name} a été déconnecté.')),
    );
  }

  Future<void> _confirmDisconnectAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Déconnecter tous les appareils ?'),
        content: const Text(
          'Tous les autres appareils connectés à votre compte WaveFlix seront déconnectés immédiatement. Vous devrez vous reconnecter pour continuer à regarder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Tout déconnecter'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() {
      _devices = _devices.where((d) => d.isCurrent).toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tous les autres appareils ont été déconnectés.'),
      ),
    );
  }

  void _showTransferProfileSheet(String profileName) {
    final transferCode =
        'TR-${1000 + _random.nextInt(9000)}-${100 + _random.nextInt(900)}';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.divider,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      color: AppTheme.accentPurple,
                      size: 26,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Transférer un profil',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Transférez le profil « $profileName » (historique, Ma Liste, préférences et recommandations) vers un autre compte WaveFlix.',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.accentPurple.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Code de transfert temporaire (valable 15 min)',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        transferCode,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: transferCode));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Code $transferCode copié.'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(color: AppTheme.divider),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copier le code'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Demande de transfert générée pour « $profileName ».',
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.accentPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Confirmer'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = Responsive.horizontalPadding(context);
    AccountState? account;
    try {
      account = context.watch<AccountState>();
    } catch (_) {
      account = null;
    }
    final activeProfileName = account?.activeProfile.name ?? 'Principal';
    final hasOtherDevices = _devices.any((d) => !d.isCurrent);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Sécurité & Appareils'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 32),
        children: [
          _buildSecurityBanner(activeProfileName),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Appareils connectés',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${_devices.length} actif${_devices.length > 1 ? 's' : ''}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._devices.map(_buildDeviceTile),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: hasOtherDevices ? _confirmDisconnectAll : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryRed,
                side: BorderSide(
                  color: hasOtherDevices
                      ? AppTheme.primaryRed.withValues(alpha: 0.65)
                      : AppTheme.divider,
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: const Text(
                'Déconnecter tous les appareils',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 26),
          const Text(
            'Activité de visionnage',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ..._viewingHistory.map(_buildViewingLogTile),
        ],
      ),
    );
  }

  Widget _buildSecurityBanner(String profileName) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: AppTheme.success,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Compte sécurisé',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Profil actif : $profileName • Vérifiez vos sessions ci-dessous.',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _showTransferProfileSheet(profileName),
            child: const Text(
              'Transférer',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceTile(_ConnectedDevice device) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: device.isCurrent
              ? AppTheme.success.withValues(alpha: 0.45)
              : AppTheme.divider,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              device.icon,
              color: device.isCurrent ? AppTheme.success : AppTheme.textPrimary,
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
                        device.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (device.isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Cet appareil',
                          style: TextStyle(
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
                  '${device.platform} • ${device.location}',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  device.lastActive,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          if (!device.isCurrent)
            TextButton(
              onPressed: () => _disconnectDevice(device),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryRed,
              ),
              child: const Text(
                'Déconnecter',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildViewingLogTile(_ViewingLogEntry entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.history_rounded,
            color: AppTheme.textSecondary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.profileName} • ${entry.device}',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            entry.dateLabel,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

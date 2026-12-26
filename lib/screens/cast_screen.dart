import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

enum _CastDeviceType {
  smartTv,
  chromecast,
  webBrowser,
  tablet,
}

class _CastDevice {
  final String id;
  final String name;
  final String typeLabel;
  final String subtitle;
  final String qualityBadge;
  final int latencyMs;
  final _CastDeviceType type;
  final bool isConnected;

  const _CastDevice({
    required this.id,
    required this.name,
    required this.typeLabel,
    required this.subtitle,
    required this.qualityBadge,
    required this.latencyMs,
    required this.type,
    this.isConnected = false,
  });

  _CastDevice copyWith({
    bool? isConnected,
    int? latencyMs,
  }) {
    return _CastDevice(
      id: id,
      name: name,
      typeLabel: typeLabel,
      subtitle: subtitle,
      qualityBadge: qualityBadge,
      latencyMs: latencyMs ?? this.latencyMs,
      type: type,
      isConnected: isConnected ?? this.isConnected,
    );
  }

  IconData get icon {
    switch (type) {
      case _CastDeviceType.smartTv:
        return Icons.tv_rounded;
      case _CastDeviceType.chromecast:
        return Icons.cast_connected_rounded;
      case _CastDeviceType.webBrowser:
        return Icons.language_rounded;
      case _CastDeviceType.tablet:
        return Icons.tablet_mac_rounded;
    }
  }
}

class CastScreen extends StatefulWidget {
  final String? mediaTitle;

  const CastScreen({
    super.key,
    this.mediaTitle,
  });

  @override
  State<CastScreen> createState() => _CastScreenState();
}

class _CastScreenState extends State<CastScreen> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _radarController;
  final Random _random = Random();

  Timer? _scanTimer;
  Timer? _playbackTimer;

  bool _isScanning = false;
  bool _hasCompletedScanOnce = false;
  bool _isScreenSharing = false;
  bool _isPlaying = true;
  bool _isMuted = false;
  double _volume = 0.78;
  double _previousVolume = 0.78;
  String _mirrorQuality = '1080p Fluide';
  String _syncCode = 'WF-8492';

  int _positionSeconds = 862; // 14:22
  static const int _durationSeconds = 2890; // 48:10

  late List<_CastDevice> _devices;

  static const List<String> _mirrorQualities = [
    '1080p Fluide',
    '4K HDR',
    'Faible latence',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _devices = const [
      _CastDevice(
        id: 'smart_tv_salon',
        name: 'Samsung QLED 4K Salon',
        typeLabel: 'Smart TV',
        subtitle: 'Tizen OS • Wi-Fi 6 (5 GHz)',
        qualityBadge: '4K HDR',
        latencyMs: 12,
        type: _CastDeviceType.smartTv,
        isConnected: true,
      ),
      _CastDevice(
        id: 'chromecast_chambre',
        name: 'Chromecast Ultra Chambre',
        typeLabel: 'Chromecast',
        subtitle: 'Google Cast • HDMI 2',
        qualityBadge: 'Dolby Vision',
        latencyMs: 18,
        type: _CastDeviceType.chromecast,
        isConnected: false,
      ),
      _CastDevice(
        id: 'web_browser_bureau',
        name: 'Chrome — Poste Bureau',
        typeLabel: 'Navigateur Web',
        subtitle: 'WebRTC Multi-Sync • Bureau',
        qualityBadge: '1080p 60fps',
        latencyMs: 9,
        type: _CastDeviceType.webBrowser,
        isConnected: false,
      ),
      _CastDevice(
        id: 'tablet_cuisine',
        name: 'iPad Pro 13" Cuisine',
        typeLabel: 'Tablette',
        subtitle: 'WaveCast Air • Wi-Fi',
        qualityBadge: '2K Retina',
        latencyMs: 15,
        type: _CastDeviceType.tablet,
        isConnected: false,
      ),
    ];

    _playbackTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isPlaying || _connectedCount == 0) return;
      setState(() {
        if (_positionSeconds < _durationSeconds) {
          _positionSeconds++;
        } else {
          _positionSeconds = 0;
        }
      });
    });
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _playbackTimer?.cancel();
    _pulseController.dispose();
    _radarController.dispose();
    super.dispose();
  }

  int get _connectedCount =>
      _devices.where((device) => device.isConnected).length;

  String get _effectiveMediaTitle {
    final title = widget.mediaTitle?.trim();
    if (title != null && title.isNotEmpty) return title;
    return 'Session WaveFlix Multi-Écrans';
  }

  void _startDeviceScan() {
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
    });
    _radarController.repeat();

    _scanTimer?.cancel();
    _scanTimer = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;

      setState(() {
        _isScanning = false;
        _radarController.stop();
        _radarController.reset();

        _devices = _devices
            .map(
              (d) => d.copyWith(
                latencyMs: (d.latencyMs + _random.nextInt(5) - 2).clamp(6, 35),
              ),
            )
            .toList();

        if (!_hasCompletedScanOnce) {
          _hasCompletedScanOnce = true;
          _devices = [
            ..._devices,
            const _CastDevice(
              id: 'smart_tv_cine',
              name: 'LG OLED C3 Home Cinéma',
              typeLabel: 'Smart TV',
              subtitle: 'webOS 24 • Ethernet Gigabit',
              qualityBadge: '4K Atmos',
              latencyMs: 7,
              type: _CastDeviceType.smartTv,
              isConnected: false,
            ),
          ];
        }
      });

      _showSnackBar(
        '${_devices.length} appareils détectés sur le réseau local.',
        icon: Icons.radar_rounded,
      );
    });
  }

  void _toggleDeviceConnection(String deviceId) {
    late _CastDevice updatedDevice;
    setState(() {
      _devices = _devices.map((device) {
        if (device.id != deviceId) return device;
        updatedDevice = device.copyWith(isConnected: !device.isConnected);
        return updatedDevice;
      }).toList();
    });

    _showSnackBar(
      updatedDevice.isConnected
          ? '${updatedDevice.name} connecté à la diffusion.'
          : '${updatedDevice.name} déconnecté.',
      icon: updatedDevice.isConnected
          ? Icons.cast_connected_rounded
          : Icons.cast_rounded,
    );
  }

  void _connectAllDevices() {
    setState(() {
      _devices = _devices.map((d) => d.copyWith(isConnected: true)).toList();
    });
    _showSnackBar(
      'Tous les écrans (${_devices.length}) sont maintenant synchronisés.',
      icon: Icons.devices_rounded,
    );
  }

  void _disconnectAllDevices() {
    setState(() {
      _devices = _devices.map((d) => d.copyWith(isConnected: false)).toList();
      _isScreenSharing = false;
    });
    _showSnackBar(
      'Tous les écrans ont été déconnectés.',
      icon: Icons.link_off_rounded,
    );
  }

  void _toggleScreenSharing(bool enabled) {
    setState(() {
      _isScreenSharing = enabled;
      if (enabled && _connectedCount == 0 && _devices.isNotEmpty) {
        _devices = [
          _devices.first.copyWith(isConnected: true),
          ..._devices.skip(1),
        ];
      }
    });

    _showSnackBar(
      enabled
          ? 'Partage d\'écran en direct activé sur $_connectedCount écran(s).'
          : 'Partage d\'écran en direct arrêté.',
      icon: enabled
          ? Icons.screen_share_rounded
          : Icons.stop_screen_share_rounded,
    );
  }

  void _seekRelative(int deltaSeconds) {
    setState(() {
      _positionSeconds =
          (_positionSeconds + deltaSeconds).clamp(0, _durationSeconds);
    });
  }

  void _togglePlayPause() {
    if (_connectedCount == 0) {
      _showSnackBar(
        'Connectez au moins un écran pour contrôler la lecture.',
        icon: Icons.info_outline_rounded,
      );
      return;
    }
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  void _toggleMute() {
    setState(() {
      if (_isMuted) {
        _isMuted = false;
        _volume = _previousVolume > 0 ? _previousVolume : 0.6;
      } else {
        _previousVolume = _volume;
        _isMuted = true;
        _volume = 0.0;
      }
    });
  }

  Future<void> _copySyncCode() async {
    await Clipboard.setData(ClipboardData(text: _syncCode));
    if (!mounted) return;
    _showSnackBar(
      'Code de synchronisation $_syncCode copié dans le presse-papiers.',
      icon: Icons.check_circle_rounded,
    );
  }

  void _regenerateSyncCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final suffix = List.generate(
      4,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
    setState(() {
      _syncCode = 'WF-$suffix';
    });
    _showSnackBar(
      'Nouveau code généré : $_syncCode',
      icon: Icons.sync_rounded,
    );
  }

  void _showSnackBar(String message, {IconData icon = Icons.info_rounded}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: AppTheme.primaryRed, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = Responsive.horizontalPadding(context);
    final isWide = Responsive.width(context) >= 920;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Retour',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 4,
        title: const Row(
          children: [
            Icon(Icons.cast_connected_rounded,
                color: AppTheme.primaryRed, size: 22),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Diffusion & Multi-écrans',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _StatusBadge(
              connectedCount: _connectedCount,
              isScreenSharing: _isScreenSharing,
              pulseAnimation: _pulseController,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            12,
            horizontalPad,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMediaContextBanner(),
                  const SizedBox(height: 18),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            children: [
                              _buildScanningCard(),
                              const SizedBox(height: 16),
                              _buildScreenSharingCard(),
                              const SizedBox(height: 20),
                              _buildDeviceListSection(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 4,
                          child: _buildRemoteControlPanel(),
                        ),
                      ],
                    )
                  else ...[
                    _buildScanningCard(),
                    const SizedBox(height: 16),
                    _buildScreenSharingCard(),
                    const SizedBox(height: 20),
                    _buildDeviceListSection(),
                    const SizedBox(height: 20),
                    _buildRemoteControlPanel(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMediaContextBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryRed.withValues(alpha: 0.16),
            AppTheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.primaryRed.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryRed.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.live_tv_rounded,
              color: AppTheme.primaryRed,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.mediaTitle != null &&
                          widget.mediaTitle!.trim().isNotEmpty
                      ? 'MÉDIA PRÊT POUR LA DIFFUSION'
                      : 'HUB MULTI-ÉCRANS WAVEFLIX',
                  style: const TextStyle(
                    color: AppTheme.primaryRed,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _effectiveMediaTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _connectedCount == 0
                      ? 'Sélectionnez un ou plusieurs appareils pour diffuser simultanément.'
                      : 'Synchronisé sur $_connectedCount écran${_connectedCount > 1 ? 's' : ''} • Latence ultra-faible',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanningCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isScanning
              ? AppTheme.primaryRed.withValues(alpha: 0.6)
              : AppTheme.divider,
        ),
      ),
      child: Row(
        children: [
          _AnimatedScannerOrb(
            isScanning: _isScanning,
            radarController: _radarController,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isScanning
                      ? 'Analyse du réseau local...'
                      : 'Détection des écrans à proximité',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isScanning
                      ? 'Recherche de Smart TV, Chromecast, navigateurs et tablettes...'
                      : '${_devices.length} appareils disponibles sur votre Wi-Fi',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isScanning ? null : _startDeviceScan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppTheme.primaryRed.withValues(alpha: 0.45),
                        disabledForegroundColor: Colors.white70,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.search_rounded, size: 18),
                      label: Text(
                        _isScanning
                            ? 'Recherche en cours...'
                            : 'Rechercher des appareils',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (_isScanning)
                      const Text(
                        'Wi-Fi Direct • mDNS',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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

  Widget _buildScreenSharingCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        gradient: _isScreenSharing
            ? LinearGradient(
                colors: [
                  AppTheme.primaryRed.withValues(alpha: 0.14),
                  AppTheme.accentPurple.withValues(alpha: 0.08),
                  AppTheme.surface,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        border: Border.all(
          color: _isScreenSharing
              ? AppTheme.primaryRed.withValues(alpha: 0.65)
              : AppTheme.divider,
          width: _isScreenSharing ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _isScreenSharing
                      ? AppTheme.primaryRed
                      : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isScreenSharing
                      ? Icons.screen_share_rounded
                      : Icons.mobile_screen_share_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            "Partage d'écran en direct",
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_isScreenSharing) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryRed,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'EN DIRECT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _isScreenSharing
                          ? 'Miroir actif vers $_connectedCount écran${_connectedCount > 1 ? 's' : ''} connecté${_connectedCount > 1 ? 's' : ''} ($_mirrorQuality)'
                          : 'Dupliquez votre écran en temps réel sur tous les appareils connectés',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _isScreenSharing,
                onChanged: _toggleScreenSharing,
                thumbColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.white;
                  }
                  return AppTheme.textSecondary;
                }),
                activeTrackColor: AppTheme.primaryRed,
                inactiveTrackColor: AppTheme.surfaceElevated,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _mirrorQualities.map((quality) {
              final selected = _mirrorQuality == quality;
              return ChoiceChip(
                label: Text(quality),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _mirrorQuality = quality;
                  });
                },
                selectedColor: AppTheme.primaryRed.withValues(alpha: 0.25),
                backgroundColor: AppTheme.surfaceElevated,
                side: BorderSide(
                  color: selected ? AppTheme.primaryRed : AppTheme.divider,
                ),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceListSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Appareils multi-écrans',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$_connectedCount sur ${_devices.length} écrans connectés simultanément',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _connectedCount == _devices.length
                  ? _disconnectAllDevices
                  : _connectAllDevices,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryRed,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              child: Text(
                _connectedCount == _devices.length
                    ? 'Tout déconnecter'
                    : 'Tout connecter',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _devices.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final device = _devices[index];
            return _DeviceCard(
              device: device,
              isScreenSharing: _isScreenSharing,
              onToggle: () => _toggleDeviceConnection(device.id),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRemoteControlPanel() {
    final progress = (_positionSeconds / _durationSeconds).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _connectedCount > 0
              ? AppTheme.primaryRed.withValues(alpha: 0.4)
              : AppTheme.divider,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.settings_remote_rounded,
                  color: AppTheme.primaryRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Télécommande synchronisée',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Contrôle unifié de tous les écrans actifs',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _effectiveMediaTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isPlaying && _connectedCount > 0
                          ? 'LECTURE'
                          : 'EN PAUSE',
                      style: TextStyle(
                        color: _isPlaying && _connectedCount > 0
                            ? AppTheme.success
                            : AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppTheme.divider,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryRed,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_positionSeconds),
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                    Text(
                      _formatDuration(_durationSeconds),
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _RemoteActionButton(
                icon: Icons.replay_10_rounded,
                label: '-10s',
                onTap: () => _seekRelative(-10),
              ),
              GestureDetector(
                onTap: _togglePlayPause,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryRed.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying && _connectedCount > 0
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
              _RemoteActionButton(
                icon: Icons.forward_10_rounded,
                label: '+10s',
                onTap: () => _seekRelative(10),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              IconButton(
                onPressed: _toggleMute,
                tooltip: _isMuted || _volume == 0 ? 'Réactiver le son' : 'Muet',
                icon: Icon(
                  _isMuted || _volume == 0
                      ? Icons.volume_off_rounded
                      : _volume < 0.5
                          ? Icons.volume_down_rounded
                          : Icons.volume_up_rounded,
                  color: AppTheme.textSecondary,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppTheme.primaryRed,
                    inactiveTrackColor: AppTheme.surfaceElevated,
                    thumbColor: Colors.white,
                    overlayColor: AppTheme.primaryRed.withValues(alpha: 0.2),
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: _volume,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (value) {
                      setState(() {
                        _volume = value;
                        _isMuted = value == 0.0;
                        if (value > 0) {
                          _previousVolume = value;
                        }
                      });
                    },
                  ),
                ),
              ),
              SizedBox(
                width: 42,
                child: Text(
                  '${(_volume * 100).round()}%',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AppTheme.divider, height: 28),
          const Text(
            'Code de synchronisation rapide',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Partagez ce code pour joindre un autre navigateur ou téléviseur.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.divider),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.qr_code_2_rounded,
                  color: AppTheme.primaryRed,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _syncCode,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _regenerateSyncCode,
                  tooltip: 'Générer un nouveau code',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppTheme.textSecondary,
                    size: 20,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _copySyncCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text(
                    'Copier',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final int connectedCount;
  final bool isScreenSharing;
  final Animation<double> pulseAnimation;

  const _StatusBadge({
    required this.connectedCount,
    required this.isScreenSharing,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final active = connectedCount > 0;
    final badgeColor = isScreenSharing
        ? AppTheme.primaryRed
        : active
            ? AppTheme.success
            : AppTheme.textMuted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulseAnimation,
            builder: (context, _) {
              final scale = active ? 0.85 + (pulseAnimation.value * 0.3) : 1.0;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 7),
          Text(
            active
                ? '$connectedCount écran${connectedCount > 1 ? 's' : ''}'
                : 'Hors ligne',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedScannerOrb extends StatelessWidget {
  final bool isScanning;
  final AnimationController radarController;

  const _AnimatedScannerOrb({
    required this.isScanning,
    required this.radarController,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isScanning)
            AnimatedBuilder(
              animation: radarController,
              builder: (context, _) {
                final t = radarController.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 34 + (30 * t),
                      height: 34 + (30 * t),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.primaryRed.withValues(alpha: 1.0 - t),
                          width: 2,
                        ),
                      ),
                    ),
                    Container(
                      width: 24 + (24 * ((t + 0.5) % 1.0)),
                      height: 24 + (24 * ((t + 0.5) % 1.0)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.primaryRed.withValues(
                          alpha: 0.22 * (1.0 - ((t + 0.5) % 1.0)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.surfaceElevated,
                border: Border.all(color: AppTheme.divider),
              ),
            ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isScanning
                  ? AppTheme.primaryRed
                  : AppTheme.primaryRed.withValues(alpha: 0.16),
            ),
            child: Icon(
              isScanning ? Icons.wifi_tethering_rounded : Icons.radar_rounded,
              color: isScanning ? Colors.white : AppTheme.primaryRed,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final _CastDevice device;
  final bool isScreenSharing;
  final VoidCallback onToggle;

  const _DeviceCard({
    required this.device,
    required this.isScreenSharing,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final connected = device.isConnected;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: connected
                ? AppTheme.surfaceElevated
                : AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: connected
                  ? AppTheme.primaryRed.withValues(alpha: 0.7)
                  : AppTheme.divider,
              width: connected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: connected,
                onChanged: (_) => onToggle(),
                activeColor: AppTheme.primaryRed,
                checkColor: Colors.white,
                side: const BorderSide(color: AppTheme.textMuted, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: connected
                      ? AppTheme.primaryRed.withValues(alpha: 0.18)
                      : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  device.icon,
                  color: connected
                      ? AppTheme.primaryRed
                      : AppTheme.textSecondary,
                  size: 22,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            device.typeLabel,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${device.subtitle} • ${device.qualityBadge} • ${device.latencyMs} ms',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (connected && isScreenSharing) ...[
                      const SizedBox(height: 4),
                      const Row(
                        children: [
                          Icon(
                            Icons.screen_share_rounded,
                            color: AppTheme.success,
                            size: 13,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Miroir d\'écran actif',
                            style: TextStyle(
                              color: AppTheme.success,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: onToggle,
                style: OutlinedButton.styleFrom(
                  backgroundColor: connected
                      ? AppTheme.primaryRed.withValues(alpha: 0.16)
                      : Colors.transparent,
                  foregroundColor:
                      connected ? Colors.white : AppTheme.textPrimary,
                  side: BorderSide(
                    color: connected ? AppTheme.primaryRed : AppTheme.divider,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  connected ? 'Connecté' : 'Connecter',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RemoteActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RemoteActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 68,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.textPrimary, size: 26),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

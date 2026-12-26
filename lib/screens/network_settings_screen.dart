import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

class NetworkSettingsScreen extends StatefulWidget {
  const NetworkSettingsScreen({super.key});

  @override
  State<NetworkSettingsScreen> createState() => _NetworkSettingsScreenState();
}

class _NetworkSettingsScreenState extends State<NetworkSettingsScreen> {
  static const String _kAutoHdWifi = 'wf_net_auto_hd_wifi';
  static const String _kCellularQuality = 'wf_net_cellular_quality';
  static const String _kBufferingLevel = 'wf_net_buffering_level';
  static const String _kAutoPreloadNext = 'wf_net_auto_preload_next';

  static const List<String> _cellularQualities = [
    'Économie',
    'Standard',
    'Haute',
  ];

  static const List<String> _bufferingLabels = [
    'Normal',
    'Renforcé',
    'Ultra-fluide',
  ];

  bool _loading = true;
  bool _autoHdWifi = true;
  String _cellularQuality = 'Standard';
  int _bufferingLevel = 1;
  bool _autoPreloadNext = true;
  bool _clearingCache = false;
  bool _cacheClearedOnce = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final savedQuality = prefs.getString(_kCellularQuality);
    final savedBuffering = prefs.getInt(_kBufferingLevel);

    if (!mounted) return;
    setState(() {
      _autoHdWifi = prefs.getBool(_kAutoHdWifi) ?? true;
      _cellularQuality = _cellularQualities.contains(savedQuality)
          ? savedQuality!
          : 'Standard';
      _bufferingLevel =
          (savedBuffering != null && savedBuffering >= 0 && savedBuffering <= 2)
              ? savedBuffering
              : 1;
      _autoPreloadNext = prefs.getBool(_kAutoPreloadNext) ?? true;
      _loading = false;
    });
  }

  Future<void> _setAutoHdWifi(bool value) async {
    setState(() => _autoHdWifi = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoHdWifi, value);
  }

  Future<void> _setCellularQuality(String quality) async {
    setState(() => _cellularQuality = quality);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCellularQuality, quality);
  }

  Future<void> _setBufferingLevel(int level) async {
    final clamped = level.clamp(0, 2);
    setState(() => _bufferingLevel = clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBufferingLevel, clamped);
  }

  Future<void> _setAutoPreloadNext(bool value) async {
    setState(() => _autoPreloadNext = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoPreloadNext, value);
  }

  String _cellularSubtitle(String quality) {
    switch (quality) {
      case 'Économie':
        return 'Jusqu’à 480p • ~0,3 Go/h • Idéal pour limiter la 4G/5G';
      case 'Haute':
        return 'Jusqu’à 1080p • ~2,5 Go/h • Détails optimaux sur mobile';
      case 'Standard':
      default:
        return 'Jusqu’à 720p • ~0,7 Go/h • Équilibre qualité et consommation';
    }
  }

  String _bufferingDescription(int level) {
    switch (level) {
      case 0:
        return 'Démarrage rapide avec tampon standard sur connexion stable.';
      case 2:
        return 'Anticipe jusqu’à 45 s de lecture pour éviter toute coupure en mobilité.';
      case 1:
      default:
        return 'Ajuste dynamiquement le tampon pour absorber les micro-coupures réseau.';
    }
  }

  Future<void> _clearMediaCache() async {
    if (_clearingCache) return;
    setState(() => _clearingCache = true);

    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();

    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    setState(() {
      _clearingCache = false;
      _cacheClearedOnce = true;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: AppTheme.success,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text('Cache images & vidéo vidé avec succès.'),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Streaming & Réseau'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryRed,
                strokeWidth: 2.5,
              ),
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
                      _SectionCard(
                        title: 'QUALITÉ & RÉSEAU',
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(
                              Icons.wifi_rounded,
                              color: AppTheme.textPrimary,
                            ),
                            title: const Text('HD automatique en Wi-Fi'),
                            subtitle: const Text(
                              'Active automatiquement la haute définition dès qu’un réseau Wi-Fi est disponible.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            value: _autoHdWifi,
                            activeThumbColor: AppTheme.primaryRed,
                            onChanged: _setAutoHdWifi,
                          ),
                          const Divider(color: AppTheme.divider),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.signal_cellular_alt_rounded,
                                      color: AppTheme.textPrimary,
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Qualité sur réseau mobile',
                                            style: TextStyle(
                                              color: AppTheme.textPrimary,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _cellularSubtitle(_cellularQuality),
                                            style: const TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _cellularQualities.map((quality) {
                                    final selected = quality == _cellularQuality;
                                    return ChoiceChip(
                                      label: Text(quality),
                                      selected: selected,
                                      selectedColor: AppTheme.primaryRed,
                                      backgroundColor: AppTheme.surfaceElevated,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : AppTheme.textSecondary,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      onSelected: (_) =>
                                          _setCellularQuality(quality),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SectionCard(
                        title: 'LECTURE CONTINUE & TAMPON',
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.speed_rounded,
                                      color: AppTheme.textPrimary,
                                    ),
                                    const SizedBox(width: 16),
                                    const Expanded(
                                      child: Text(
                                        'Mise en tampon adaptative sans coupure',
                                        style: TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.accentPurple
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _bufferingLabels[_bufferingLevel],
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Padding(
                                  padding: const EdgeInsets.only(left: 40),
                                  child: Text(
                                    _bufferingDescription(_bufferingLevel),
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: AppTheme.primaryRed,
                                    inactiveTrackColor: AppTheme.surfaceElevated,
                                    thumbColor: AppTheme.primaryRed,
                                    overlayColor: AppTheme.primaryRed
                                        .withValues(alpha: 0.18),
                                    tickMarkShape: const RoundSliderTickMarkShape(
                                      tickMarkRadius: 3,
                                    ),
                                    activeTickMarkColor: Colors.white,
                                    inactiveTickMarkColor: AppTheme.textMuted,
                                  ),
                                  child: Slider(
                                    min: 0,
                                    max: 2,
                                    divisions: 2,
                                    value: _bufferingLevel.toDouble(),
                                    label: _bufferingLabels[_bufferingLevel],
                                    onChanged: (value) =>
                                        _setBufferingLevel(value.round()),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: List.generate(
                                      _bufferingLabels.length,
                                      (index) {
                                        final active = index == _bufferingLevel;
                                        return Text(
                                          _bufferingLabels[index],
                                          style: TextStyle(
                                            color: active
                                                ? AppTheme.textPrimary
                                                : AppTheme.textMuted,
                                            fontSize: 12,
                                            fontWeight: active
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(color: AppTheme.divider),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(
                              Icons.skip_next_rounded,
                              color: AppTheme.textPrimary,
                            ),
                            title: const Text(
                              'Préchargement auto de l’épisode suivant',
                            ),
                            subtitle: const Text(
                              'Précharge le début du prochain épisode pour une transition instantanée.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            value: _autoPreloadNext,
                            activeThumbColor: AppTheme.primaryRed,
                            onChanged: _setAutoPreloadNext,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SectionCard(
                        title: 'STOCKAGE & CACHE',
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.cleaning_services_rounded,
                              color: AppTheme.textPrimary,
                            ),
                            title: const Text('Cache temporaire images & vidéo'),
                            subtitle: Text(
                              _cacheClearedOnce
                                  ? 'Cache nettoyé pour cette session.'
                                  : 'Libère les miniatures et segments vidéo mis en mémoire.',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 46,
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: _clearingCache
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppTheme.primaryRed,
                                      ),
                                    )
                                  : const Icon(Icons.delete_sweep_rounded),
                              label: const Text(
                                'Vider le cache images & vidéo',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryRed,
                                side: BorderSide(
                                  color: AppTheme.primaryRed.withValues(
                                    alpha: 0.65,
                                  ),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed:
                                  _clearingCache ? null : _clearMediaCache,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

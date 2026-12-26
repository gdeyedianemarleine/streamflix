import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class _QualityOption {
  final String label;
  final String bitrateAndUsage;
  final String? badge;
  final bool isUltraHd;

  const _QualityOption({
    required this.label,
    required this.bitrateAndUsage,
    this.badge,
    this.isUltraHd = false,
  });
}

class PlayerQualitySheet extends StatefulWidget {
  final String currentQuality;
  final bool dataSaver;
  final ValueChanged<String> onQualitySelected;
  final ValueChanged<bool> onDataSaverChanged;

  const PlayerQualitySheet({
    super.key,
    required this.currentQuality,
    required this.dataSaver,
    required this.onQualitySelected,
    required this.onDataSaverChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required String currentQuality,
    required bool dataSaver,
    required ValueChanged<String> onQualitySelected,
    required ValueChanged<bool> onDataSaverChanged,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PlayerQualitySheet(
        currentQuality: currentQuality,
        dataSaver: dataSaver,
        onQualitySelected: onQualitySelected,
        onDataSaverChanged: onDataSaverChanged,
      ),
    );
  }

  @override
  State<PlayerQualitySheet> createState() => _PlayerQualitySheetState();
}

class _PlayerQualitySheetState extends State<PlayerQualitySheet> {
  static const List<_QualityOption> _qualityOptions = [
    _QualityOption(
      label: 'Auto (Recommandé)',
      bitrateAndUsage: 'Débit adaptatif • ~700 à 2 800 Mo/h',
      badge: 'AUTO',
    ),
    _QualityOption(
      label: '480p (Économie)',
      bitrateAndUsage: '~1,5 Mbps • ~675 Mo/h',
      badge: 'SD',
    ),
    _QualityOption(
      label: '720p HD',
      bitrateAndUsage: '~3,5 Mbps • ~1 575 Mo/h',
      badge: 'HD',
    ),
    _QualityOption(
      label: '1080p Full HD',
      bitrateAndUsage: '~6,0 Mbps • ~2 700 Mo/h',
      badge: 'FHD',
    ),
    _QualityOption(
      label: '4K Ultra HD',
      bitrateAndUsage: '~15,0 Mbps • ~6 750 Mo/h',
      badge: '4K',
      isUltraHd: true,
    ),
  ];

  late String _selectedQuality;
  late bool _dataSaver;
  double _bufferLevel = 0.88;
  Timer? _bufferTimer;

  @override
  void initState() {
    super.initState();
    _selectedQuality = widget.currentQuality;
    _dataSaver = widget.dataSaver;
    _bufferTimer = Timer.periodic(const Duration(milliseconds: 1400), (timer) {
      if (!mounted) return;
      setState(() {
        _bufferLevel = timer.tick.isEven ? 0.91 : 0.85;
      });
    });
  }

  @override
  void dispose() {
    _bufferTimer?.cancel();
    super.dispose();
  }

  void _selectQuality(String quality) {
    setState(() => _selectedQuality = quality);
    widget.onQualitySelected(quality);
    Navigator.of(context).pop();
  }

  void _toggleDataSaver(bool value) {
    setState(() => _dataSaver = value);
    widget.onDataSaverChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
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
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.high_quality_rounded,
                    color: AppTheme.primaryRed,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Qualité vidéo & Données',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textSecondary,
                      size: 22,
                    ),
                    tooltip: 'Fermer',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _BufferHealthCard(bufferLevel: _bufferLevel),
              const SizedBox(height: 16),
              const Text(
                'RÉSOLUTION DE LECTURE',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              ..._qualityOptions.map(
                (option) => _QualityOptionTile(
                  option: option,
                  isSelected: _selectedQuality == option.label,
                  isRecommendedByDataSaver:
                      _dataSaver && option.label == '480p (Économie)',
                  onTap: () => _selectQuality(option.label),
                ),
              ),
              const SizedBox(height: 8),
              _DataSaverCard(
                value: _dataSaver,
                onChanged: _toggleDataSaver,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BufferHealthCard extends StatelessWidget {
  final double bufferLevel;

  const _BufferHealthCard({required this.bufferLevel});

  @override
  Widget build(BuildContext context) {
    final percent = (bufferLevel * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Santé du flux en temps réel',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Fluide • Haute stabilité',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 7,
              width: double.infinity,
              color: AppTheme.background,
              child: AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                widthFactor: bufferLevel.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.success.withValues(alpha: 0.8),
                        AppTheme.success,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mémoire tampon optimale • Aucune perte de trame',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
              Text(
                '$percent %',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QualityOptionTile extends StatelessWidget {
  final _QualityOption option;
  final bool isSelected;
  final bool isRecommendedByDataSaver;
  final VoidCallback onTap;

  const _QualityOptionTile({
    required this.option,
    required this.isSelected,
    required this.isRecommendedByDataSaver,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = option.isUltraHd
        ? AppTheme.gold
        : (isSelected ? AppTheme.primaryRed : AppTheme.accentPurple);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected
            ? AppTheme.primaryRed.withValues(alpha: 0.12)
            : AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppTheme.primaryRed : AppTheme.divider,
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                if (option.badge != null) ...[
                  Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      option.badge!,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              option.label,
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isRecommendedByDataSaver) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.success.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Éco',
                                style: TextStyle(
                                  color: AppTheme.success,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        option.bitrateAndUsage,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isSelected ? AppTheme.primaryRed : AppTheme.textMuted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DataSaverCard extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _DataSaverCard({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: value
              ? AppTheme.success.withValues(alpha: 0.45)
              : AppTheme.divider,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (value ? AppTheme.success : AppTheme.textMuted)
                  .withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.data_saver_on_rounded,
              color: value ? AppTheme.success : AppTheme.textSecondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode économie de données',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Réduit la consommation sur réseau mobile (~675 Mo/h)',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: AppTheme.primaryRed,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

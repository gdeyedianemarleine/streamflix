import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Immutable configuration describing how video subtitles are rendered.
class SubtitleStyleConfig {
  final double fontSize;
  final int textColorValue;
  final bool hasBackground;
  final bool bold;

  const SubtitleStyleConfig({
    this.fontSize = 18.0,
    this.textColorValue = 0xFFFFFFFF,
    this.hasBackground = true,
    this.bold = false,
  });

  Color get textColor => Color(textColorValue);

  SubtitleStyleConfig copyWith({
    double? fontSize,
    int? textColorValue,
    bool? hasBackground,
    bool? bold,
  }) {
    return SubtitleStyleConfig(
      fontSize: fontSize ?? this.fontSize,
      textColorValue: textColorValue ?? this.textColorValue,
      hasBackground: hasBackground ?? this.hasBackground,
      bold: bold ?? this.bold,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SubtitleStyleConfig &&
        other.fontSize == fontSize &&
        other.textColorValue == textColorValue &&
        other.hasBackground == hasBackground &&
        other.bold == bold;
  }

  @override
  int get hashCode => Object.hash(fontSize, textColorValue, hasBackground, bold);
}

class _SubtitleColorOption {
  final String label;
  final int colorValue;

  const _SubtitleColorOption({
    required this.label,
    required this.colorValue,
  });
}

/// Modal bottom sheet allowing the user to customize subtitle styling in real time.
class SubtitleStyleSheet extends StatefulWidget {
  final SubtitleStyleConfig current;
  final ValueChanged<SubtitleStyleConfig> onChanged;

  const SubtitleStyleSheet({
    super.key,
    required this.current,
    required this.onChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required SubtitleStyleConfig current,
    required ValueChanged<SubtitleStyleConfig> onChanged,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SubtitleStyleSheet(
        current: current,
        onChanged: onChanged,
      ),
    );
  }

  @override
  State<SubtitleStyleSheet> createState() => _SubtitleStyleSheetState();
}

class _SubtitleStyleSheetState extends State<SubtitleStyleSheet> {
  static const double _minFontSize = 14.0;
  static const double _maxFontSize = 28.0;
  static const String _sampleSubtitle = 'Un nouveau chapitre commence ce soir.';

  static const List<_SubtitleColorOption> _colorOptions = [
    _SubtitleColorOption(label: 'Blanc', colorValue: 0xFFFFFFFF),
    _SubtitleColorOption(label: 'Jaune', colorValue: 0xFFFACC15),
    _SubtitleColorOption(label: 'Cyan', colorValue: 0xFF22D3EE),
    _SubtitleColorOption(label: 'Vert', colorValue: 0xFF4ADE80),
  ];

  late SubtitleStyleConfig _config;

  @override
  void initState() {
    super.initState();
    _config = widget.current.copyWith(
      fontSize: widget.current.fontSize.clamp(_minFontSize, _maxFontSize),
    );
  }

  void _update(SubtitleStyleConfig next) {
    setState(() => _config = next);
    widget.onChanged(next);
  }

  String _sizeLabel(double size) {
    if (size <= 16.0) return 'Petit';
    if (size <= 22.0) return 'Moyen';
    return 'Grand';
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final clampedSize = _config.fontSize.clamp(_minFontSize, _maxFontSize);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.subtitles_rounded,
                  color: AppTheme.primaryRed,
                  size: 22,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Style des sous-titres',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _config == const SubtitleStyleConfig()
                      ? null
                      : () => _update(const SubtitleStyleConfig()),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    disabledForegroundColor: AppTheme.textMuted,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text(
                    'Réinitialiser',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Fermer',
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _LivePreviewBox(
              text: _sampleSubtitle,
              config: _config.copyWith(fontSize: clampedSize),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Taille du texte',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Text(
                    '${_sizeLabel(clampedSize)} • ${clampedSize.round()} px',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Text(
                  'Petit',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppTheme.primaryRed,
                      inactiveTrackColor: AppTheme.surfaceElevated,
                      thumbColor: Colors.white,
                      overlayColor: AppTheme.primaryRed.withValues(alpha: 0.2),
                      tickMarkShape: SliderTickMarkShape.noTickMark,
                    ),
                    child: Slider(
                      value: clampedSize,
                      min: _minFontSize,
                      max: _maxFontSize,
                      divisions: 7,
                      onChanged: (value) => _update(
                        _config.copyWith(fontSize: value),
                      ),
                    ),
                  ),
                ),
                const Text(
                  'Grand',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Couleur du texte',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < _colorOptions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _ColorChoiceCard(
                      option: _colorOptions[i],
                      selected:
                          _config.textColorValue == _colorOptions[i].colorValue,
                      onTap: () => _update(
                        _config.copyWith(
                          textColorValue: _colorOptions[i].colorValue,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),
            _StyleToggleTile(
              icon: Icons.opacity_rounded,
              title: 'Fond semi-transparent',
              subtitle: 'Améliore le contraste sur les scènes claires',
              value: _config.hasBackground,
              onChanged: (value) => _update(
                _config.copyWith(hasBackground: value),
              ),
            ),
            const SizedBox(height: 10),
            _StyleToggleTile(
              icon: Icons.format_bold_rounded,
              title: 'Texte en gras',
              subtitle: 'Renforce la lisibilité des sous-titres',
              value: _config.bold,
              onChanged: (value) => _update(
                _config.copyWith(bold: value),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryRed,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Appliquer',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LivePreviewBox extends StatelessWidget {
  final String text;
  final SubtitleStyleConfig config;

  const _LivePreviewBox({
    required this.text,
    required this.config,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF181822),
            AppTheme.background,
            Color(0xFF1E1318),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Aperçu en direct',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: config.hasBackground
                ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
                : const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: config.hasBackground
                  ? Colors.black.withValues(alpha: 0.74)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 160),
              style: TextStyle(
                color: config.textColor,
                fontSize: config.fontSize,
                fontWeight: config.bold ? FontWeight.w700 : FontWeight.w500,
                height: 1.3,
                shadows: config.hasBackground
                    ? null
                    : const [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                        Shadow(
                          color: Colors.black87,
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
              ),
              textAlign: TextAlign.center,
              child: Text(text),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorChoiceCard extends StatelessWidget {
  final _SubtitleColorOption option;
  final bool selected;
  final VoidCallback onTap;

  const _ColorChoiceCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final swatchColor = Color(option.colorValue);

    return Material(
      color: selected
          ? AppTheme.primaryRed.withValues(alpha: 0.14)
          : AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.primaryRed : AppTheme.divider,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: swatchColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: Colors.black,
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? AppTheme.textPrimary : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StyleToggleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _StyleToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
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

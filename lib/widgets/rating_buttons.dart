import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class RatingButtons extends StatelessWidget {
  /// Rating values:
  /// - `0`: Aucun avis
  /// - `-1`: Pas pour moi
  /// - `1`: J'aime
  /// - `2`: J'adore
  final int currentRating;
  final ValueChanged<int> onRate;
  final VoidCallback onShare;

  const RatingButtons({
    super.key,
    required this.currentRating,
    required this.onRate,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ActionItem(
            icon: currentRating == -1
                ? Icons.thumb_down_alt_rounded
                : Icons.thumb_down_off_alt_rounded,
            label: 'Pas pour moi',
            isActive: currentRating == -1,
            activeColor: AppTheme.textPrimary,
            onTap: () => onRate(currentRating == -1 ? 0 : -1),
          ),
          _ActionItem(
            icon: currentRating == 1
                ? Icons.thumb_up_alt_rounded
                : Icons.thumb_up_off_alt_rounded,
            label: 'J\'aime',
            isActive: currentRating == 1,
            activeColor: AppTheme.primaryRed,
            onTap: () => onRate(currentRating == 1 ? 0 : 1),
          ),
          _ActionItem(
            icon: currentRating == 2
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            label: 'J\'adore',
            isActive: currentRating == 2,
            activeColor: AppTheme.primaryRed,
            onTap: () => onRate(currentRating == 2 ? 0 : 2),
          ),
          _ActionItem(
            icon: Icons.share_rounded,
            label: 'Partager',
            isActive: false,
            activeColor: AppTheme.textPrimary,
            onTap: onShare,
          ),
        ],
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : AppTheme.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isActive ? 1.15 : 1.0,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isActive ? AppTheme.textPrimary : AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

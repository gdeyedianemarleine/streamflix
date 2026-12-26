import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Logo officiel WAVEFLIX / VYBE composé d'une icône de lecture en dégradé
/// lumineux et d'un wordmark typographique moderne.
class VybeLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final bool showTagline;

  const VybeLogo({
    super.key,
    this.iconSize = 28,
    this.fontSize = 20,
    this.showTagline = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wordmarkColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final taglineColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final radius = iconSize * 0.3;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryPurple.withValues(alpha: 0.45),
                blurRadius: iconSize * 0.55,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: AppTheme.actionCoral.withValues(alpha: 0.28),
                blurRadius: iconSize * 0.35,
                offset: const Offset(-2, 2),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: iconSize * 0.68,
            ),
          ),
        ),
        SizedBox(width: iconSize * 0.36),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'WAVEFLIX',
                  style: TextStyle(
                    color: wordmarkColor,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: fontSize * 0.04,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'VYBE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: (fontSize * 0.46).clamp(8.5, 13.0),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
            if (showTagline) ...[
              const SizedBox(height: 3),
              Text(
                'Films, séries, live & audio',
                style: TextStyle(
                  color: taglineColor,
                  fontSize: (fontSize * 0.56).clamp(10.5, 14.0),
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Bouton d'action dégradé VYBE au format pilule/arrondi avec retour tactile
/// fluide par réduction d'échelle.
class VybeGradientButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final LinearGradient? gradient;
  final double height;

  const VybeGradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.gradient,
    this.height = 46,
  });

  @override
  State<VybeGradientButton> createState() => _VybeGradientButtonState();
}

class _VybeGradientButtonState extends State<VybeGradientButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final activeGradient = widget.gradient ?? AppTheme.primaryGradient;
    final glowColor = activeGradient.colors.isNotEmpty
        ? activeGradient.colors.first
        : AppTheme.primaryPurple;
    final secondaryGlow = activeGradient.colors.length > 1
        ? activeGradient.colors.last
        : AppTheme.actionCoral;
    final borderRadius = BorderRadius.circular(widget.height / 2);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: MouseRegion(
        cursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _setPressed(true) : null,
          onTapUp: enabled ? (_) => _setPressed(false) : null,
          onTapCancel: enabled ? () => _setPressed(false) : null,
          onTap: widget.onPressed,
          child: AnimatedScale(
            scale: _isPressed ? 0.96 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: enabled ? 1.0 : 0.45,
              duration: const Duration(milliseconds: 150),
              child: Container(
                height: widget.height,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: activeGradient,
                  borderRadius: borderRadius,
                  boxShadow: enabled
                      ? [
                          BoxShadow(
                            color: glowColor.withValues(alpha: 0.36),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                          BoxShadow(
                            color: secondaryGlow.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        color: Colors.white,
                        size: (widget.height * 0.42).clamp(16.0, 22.0),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Carte promotionnelle latérale « Pass Premium — Profitez sans limites ! »
/// avec icône couronne halo violet et CTA chaleureux « S'abonner ».
class VybeSidebarPromoCard extends StatelessWidget {
  final String planName;
  final VoidCallback onSubscribe;

  const VybeSidebarPromoCard({
    super.key,
    required this.planName,
    required this.onSubscribe,
  });

  String get _resolvedTitle {
    final trimmed = planName.trim();
    if (trimmed.isEmpty) return 'Pass Premium';
    if (trimmed.toLowerCase().startsWith('pass ')) return trimmed;
    return 'Pass $trimmed';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subtitleColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF261C45),
                  AppTheme.surface,
                ],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF3EEFF),
                  AppTheme.lightSurface,
                ],
              ),
        border: Border.all(
          color: AppTheme.primaryPurple.withValues(alpha: isDark ? 0.45 : 0.26),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color:
                AppTheme.primaryPurple.withValues(alpha: isDark ? 0.22 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          children: [
            Positioned(
              top: -26,
              right: -22,
              child: IgnorePointer(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.primaryPurple
                            .withValues(alpha: isDark ? 0.42 : 0.22),
                        AppTheme.accentMagenta.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.primaryPurple,
                              AppTheme.accentMagenta,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppTheme.primaryPurple.withValues(alpha: 0.5),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _resolvedTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Profitez sans limites !',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: VybeGradientButton(
                      label: "S'abonner",
                      icon: Icons.auto_awesome_rounded,
                      gradient: AppTheme.warmActionGradient,
                      height: 40,
                      onPressed: onSubscribe,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// État vide réutilisable au style VYBE avec halo icône, titre, sous-titre
/// et bouton d'action optionnel.
class VybeEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const VybeEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subtitleColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.primaryPurple
                          .withValues(alpha: isDark ? 0.24 : 0.14),
                      AppTheme.accentMagenta
                          .withValues(alpha: isDark ? 0.18 : 0.10),
                    ],
                  ),
                  border: Border.all(
                    color: AppTheme.primaryPurple
                        .withValues(alpha: isDark ? 0.38 : 0.22),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryPurple
                          .withValues(alpha: isDark ? 0.24 : 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: isDark ? AppTheme.actionCoral : AppTheme.primaryPurple,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              if (actionLabel != null &&
                  actionLabel!.isNotEmpty &&
                  onAction != null) ...[
                const SizedBox(height: 22),
                VybeGradientButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  height: 44,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

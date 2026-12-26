import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Écran de démarrage animé de 10 secondes pour WaveFlix.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.nextScreen});

  final Widget nextScreen;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Duration _totalDuration = Duration(seconds: 10);
  static const List<String> _loadingPhrases = [
    'Initialisation du lecteur HD...',
    'Chargement du catalogue illimité...',
    'Activation du mode sans publicité...',
    'Préparation de votre espace WaveFlix...',
  ];

  late final AnimationController _introController;
  late final AnimationController _pulseController;
  late final AnimationController _progressController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glowWidthAnimation;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _taglineFadeAnimation;

  Timer? _navigationTimer;
  Timer? _phraseTimer;
  int _phraseIndex = 0;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _progressController = AnimationController(
      vsync: this,
      duration: _totalDuration,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _glowWidthAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.3, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFadeAnimation = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    _introController.forward();
    _progressController.forward();

    _phraseTimer = Timer.periodic(
      const Duration(milliseconds: 2500),
      (_) {
        if (!mounted) return;
        setState(() {
          _phraseIndex = (_phraseIndex + 1) % _loadingPhrases.length;
        });
      },
    );

    _navigationTimer = Timer(_totalDuration, _goNext);
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    _navigationTimer?.cancel();
    _phraseTimer?.cancel();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            widget.nextScreen,
        transitionDuration: const Duration(milliseconds: 550),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _phraseTimer?.cancel();
    _introController.dispose();
    _pulseController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Halo radial cramoisi animé en arrière-plan
            AnimatedBuilder(
              animation: Listenable.merge([_fadeAnimation, _pulseAnimation]),
              builder: (context, _) {
                final intensity = 0.24 * _fadeAnimation.value * _pulseAnimation.value;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.72 + (0.14 * _pulseAnimation.value),
                      colors: [
                        AppTheme.primaryRed.withValues(alpha: intensity),
                        AppTheme.primaryRed.withValues(alpha: intensity * 0.28),
                        AppTheme.background,
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                );
              },
            ),

            // Bouton "Passer" discret en haut à droite
            Positioned(
              top: 12,
              right: 16,
              child: TextButton(
                onPressed: _goNext,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: AppTheme.divider.withValues(alpha: 0.9),
                    ),
                  ),
                  backgroundColor: AppTheme.surface.withValues(alpha: 0.5),
                ),
                child: const Text(
                  'Passer',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),

            // Wordmark central WAVEFLIX + ligne lumineuse + slogan
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 46,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 5.0,
                              height: 1.0,
                            ),
                            children: [
                              TextSpan(
                                text: 'WAVE',
                                style: TextStyle(color: AppTheme.primaryRed),
                              ),
                              TextSpan(
                                text: 'FLIX',
                                style: TextStyle(color: AppTheme.textPrimary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        AnimatedBuilder(
                          animation: _glowWidthAnimation,
                          builder: (context, _) {
                            final width = 220.0 * _glowWidthAnimation.value;
                            return Container(
                              width: width,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.primaryRed.withValues(alpha: 0.0),
                                    AppTheme.primaryRed,
                                    AppTheme.primaryRed.withValues(alpha: 0.0),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primaryRed
                                        .withValues(alpha: 0.7),
                                    blurRadius: 16,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        FadeTransition(
                          opacity: _taglineFadeAnimation,
                          child: const Text(
                            'Votre cinéma illimité, sans publicité',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Barre de progression 10s + phrases rotatives en bas
            Positioned(
              left: 32,
              right: 32,
              bottom: 44,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        child: Text(
                          _loadingPhrases[_phraseIndex],
                          key: ValueKey<int>(_phraseIndex),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AnimatedBuilder(
                        animation: _progressController,
                        builder: (context, _) {
                          final value = _progressController.value;
                          final percent = (value * 100).round();
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: value,
                                  minHeight: 5,
                                  backgroundColor: AppTheme.surfaceElevated,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    AppTheme.primaryRed,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$percent %',
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

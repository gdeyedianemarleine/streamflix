import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Écran d'introduction (onboarding) en 3 diapositives avant la création de compte.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingSlideData {
  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final Color accent;

  const _OnboardingSlideData({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.accent,
  });
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      icon: Icons.play_circle_filled_rounded,
      badge: 'SANS PUBLICITÉ',
      title: 'Streaming 100 % illimité',
      description:
          'Films, séries et animations en HD sans publicité ni redirection.',
      accent: AppTheme.primaryRed,
    ),
    _OnboardingSlideData(
      icon: Icons.download_for_offline_rounded,
      badge: 'MODE HORS-LIGNE',
      title: 'Emportez vos titres partout',
      description:
          "Téléchargez directement dans l'application et regardez hors-ligne.",
      accent: AppTheme.accentPurple,
    ),
    _OnboardingSlideData(
      icon: Icons.verified_user_rounded,
      badge: 'GENIUSPAY LIVE',
      title: 'Seulement 500 FCFA / mois',
      description:
          'Paiement sécurisé et simple via GeniusPay (Mobile Money & Carte).',
      accent: AppTheme.gold,
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSlide = _slides[_currentPage];
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Halo radial doux accordé à la diapositive active
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.32),
                  radius: 0.95,
                  colors: [
                    activeSlide.accent.withValues(alpha: 0.18),
                    AppTheme.background,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // En-tête : logo + bouton Passer
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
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
                      TextButton(
                        onPressed: widget.onFinished,
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.textSecondary,
                        ),
                        child: const Text(
                          'Passer',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Carrousel des 3 diapositives
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      final isActive = index == _currentPage;
                      return _OnboardingSlideView(
                        slide: slide,
                        isActive: isActive,
                      );
                    },
                  ),
                ),

                // Indicateurs + bouton principal
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (index) {
                            final selected = index == _currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: selected ? 28 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppTheme.primaryRed
                                    : AppTheme.divider,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: _nextPage,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primaryRed,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isLastPage ? 'Créer mon compte' : 'Suivant',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isLastPage
                                      ? Icons.arrow_forward_rounded
                                      : Icons.chevron_right_rounded,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({
    required this.slide,
    required this.isActive,
  });

  final _OnboardingSlideData slide;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 350),
            scale: isActive ? 1.0 : 0.92,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: isActive ? 1.0 : 0.5,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Badge icône lumineux
                  Container(
                    width: 128,
                    height: 128,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: slide.accent.withValues(alpha: 0.14),
                      border: Border.all(
                        color: slide.accent.withValues(alpha: 0.48),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: slide.accent.withValues(alpha: 0.35),
                          blurRadius: 42,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: Icon(
                      slide.icon,
                      color: slide.accent,
                      size: 62,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: slide.accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: slide.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      slide.badge,
                      style: TextStyle(
                        color: slide.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    slide.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    slide.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 15.5,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

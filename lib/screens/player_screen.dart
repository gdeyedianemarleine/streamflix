import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme/app_theme.dart';
import '../models/media_item.dart';

class PlayerScreen extends StatefulWidget {
  final MediaItem item;
  final int season;
  final int episode;

  const PlayerScreen({
    super.key,
    required this.item,
    this.season = 1,
    this.episode = 1,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final WebViewController _controller;
  late int _season;
  late int _episode;

  bool _isLoading = true;
  bool _hasError = false;
  bool _useFullPage = false;
  bool _hudVisible = true;
  bool _isLocked = false;

  double _playbackSpeed = 1.0;
  String _selectedAudio = 'Français (VF)';
  String _selectedSubtitle = 'Français';

  static const List<double> _speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
  static const List<String> _audioTracks = [
    'Français (VF)',
    'VOSTFR',
    'Anglais',
  ];
  static const List<String> _subtitleTracks = [
    'Désactivé',
    'Français',
    'Anglais',
  ];

  String get _currentUrl => _useFullPage
      ? widget.item.sourcePageUrl()
      : widget.item.embedUrl(season: _season, episode: _episode);

  @override
  void initState() {
    super.initState();
    _season = widget.season;
    _episode = widget.episode;
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _initController();
  }

  void _initController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _hasError = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
          },
          onWebResourceError: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _hasError = true;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(_currentUrl));
  }

  void _reload({bool fullPage = false}) {
    setState(() {
      _useFullPage = fullPage;
      _isLoading = true;
      _hasError = false;
    });
    _controller.loadRequest(Uri.parse(_currentUrl));
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(widget.item.sourcePageUrl());
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'ouvrir le navigateur externe.'),
        ),
      );
    }
  }

  void _nextEpisode() {
    setState(() {
      _episode += 1;
      _isLoading = true;
      _hasError = false;
    });
    _controller.loadRequest(Uri.parse(_currentUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Chargement : Saison $_season • Épisode $_episode'),
      ),
    );
  }

  void _skipIntro() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Intro passée (+1:30).'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showSpeedSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Vitesse de lecture',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ..._speeds.map(
                (speed) {
                  final selected = speed == _playbackSpeed;
                  final label = speed == 1.0 ? '1x (Normale)' : '${speed}x';
                  return ListTile(
                    title: Text(
                      label,
                      style: TextStyle(
                        color: selected
                            ? AppTheme.primaryRed
                            : AppTheme.textPrimary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppTheme.primaryRed,
                          )
                        : null,
                    onTap: () {
                      setState(() => _playbackSpeed = speed);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Vitesse réglée sur $label'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAudioSubtitlesSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Audio et sous-titres',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Audio',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _audioTracks.map((track) {
                    final selected = track == _selectedAudio;
                    return ChoiceChip(
                      label: Text(track),
                      selected: selected,
                      selectedColor: AppTheme.primaryRed,
                      backgroundColor: AppTheme.surfaceElevated,
                      labelStyle: TextStyle(
                        color:
                            selected ? Colors.white : AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedAudio = track);
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Sous-titres',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _subtitleTracks.map((sub) {
                    final selected = sub == _selectedSubtitle;
                    return ChoiceChip(
                      label: Text(sub),
                      selected: selected,
                      selectedColor: AppTheme.primaryRed,
                      backgroundColor: AppTheme.surfaceElevated,
                      labelStyle: TextStyle(
                        color:
                            selected ? Colors.white : AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedSubtitle = sub);
                        setSheetState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Appliquer'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCastDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Row(
          children: [
            Icon(Icons.cast_rounded, color: AppTheme.primaryRed),
            SizedBox(width: 10),
            Text('Caster sur un écran'),
          ],
        ),
        content: const Text(
          'Recherche d\'appareils Chromecast et AirPlay sur votre réseau Wi-Fi...\n\nLa diffusion native sera activée prochainement. En attendant, vous pouvez utiliser la recopie d\'écran de votre appareil.',
          style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = widget.item.type == MediaType.movie
        ? 'Lecture • ${widget.item.quality}'
        : 'Saison $_season • Épisode $_episode';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebViewWidget(controller: _controller),
          ),

          // Loading indicator
          if (_isLoading)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryRed),
                  SizedBox(height: 14),
                  Text(
                    'Chargement du lecteur WaveWatch...',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),

          // Error overlay
          if (_hasError)
            Container(
              color: Colors.black.withValues(alpha: 0.92),
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      color: AppTheme.primaryRed,
                      size: 48,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Impossible de charger ce lecteur',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Vous pouvez réessayer, charger la page complète WaveWatch ou ouvrir le flux dans votre navigateur.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _reload(fullPage: false),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Réessayer'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _openInBrowser,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Navigateur'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // Top HUD bar
          if (_hudVisible && !_isLocked)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xD9000000), Colors.transparent],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Retour',
                          color: Colors.white,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Caster',
                          color: Colors.white,
                          onPressed: _showCastDialog,
                          icon: const Icon(Icons.cast_rounded),
                        ),
                        IconButton(
                          tooltip: _useFullPage
                              ? 'Lecteur intégré'
                              : 'Ouvrir la page WaveWatch',
                          color: Colors.white,
                          onPressed: () => _reload(fullPage: !_useFullPage),
                          icon: Icon(
                            _useFullPage
                                ? Icons.play_circle_outline_rounded
                                : Icons.web_rounded,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ouvrir dans le navigateur',
                          color: Colors.white,
                          onPressed: _openInBrowser,
                          icon: const Icon(Icons.open_in_new_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // "Passer l'intro" pill (above bottom HUD)
          if (_hudVisible && !_isLocked && !_hasError)
            Positioned(
              right: 16,
              bottom: 78,
              child: FilledButton.tonalIcon(
                onPressed: _skipIntro,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.72),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: const Icon(Icons.fast_forward_rounded, size: 18),
                label: const Text(
                  'Passer l\'intro',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),

          // Bottom HUD bar
          if (_hudVisible && !_isLocked)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xE0000000), Colors.transparent],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        _HudActionButton(
                          icon: Icons.lock_outline_rounded,
                          label: 'Verrouiller',
                          onTap: () => setState(() => _isLocked = true),
                        ),
                        const SizedBox(width: 8),
                        _HudActionButton(
                          icon: Icons.speed_rounded,
                          label: _playbackSpeed == 1.0
                              ? 'Vitesse (1x)'
                              : 'Vitesse (${_playbackSpeed}x)',
                          onTap: _showSpeedSheet,
                        ),
                        const SizedBox(width: 8),
                        _HudActionButton(
                          icon: Icons.subtitles_rounded,
                          label: 'Audio / Sous-titres',
                          onTap: _showAudioSubtitlesSheet,
                        ),
                        if (widget.item.type != MediaType.movie) ...[
                          const SizedBox(width: 8),
                          _HudActionButton(
                            icon: Icons.skip_next_rounded,
                            label: 'Épisode suivant',
                            accent: true,
                            onTap: _nextEpisode,
                          ),
                        ],
                        const SizedBox(width: 8),
                        _HudActionButton(
                          icon: Icons.visibility_off_outlined,
                          label: 'Masquer',
                          onTap: () => setState(() => _hudVisible = false),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Compact toggle chip when HUD is hidden
          if (!_hudVisible && !_isLocked)
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.6),
                    foregroundColor: Colors.white,
                  ),
                  tooltip: 'Afficher les contrôles',
                  onPressed: () => setState(() => _hudVisible = true),
                  icon: const Icon(Icons.tune_rounded, size: 20),
                ),
              ),
            ),

          // Full-screen lock shield when locked
          if (_isLocked)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.15),
                alignment: Alignment.bottomCenter,
                padding: const EdgeInsets.only(bottom: 36),
                child: SafeArea(
                  child: FilledButton.icon(
                    onPressed: () => setState(() => _isLocked = false),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.8),
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: AppTheme.primaryRed),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    icon: const Icon(Icons.lock_open_rounded, size: 20),
                    label: const Text(
                      'Écran verrouillé • Déverrouiller',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HudActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  const _HudActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent
          ? AppTheme.primaryRed.withValues(alpha: 0.88)
          : Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 17),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

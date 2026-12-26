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
  bool _isLoading = true;
  bool _hasError = false;
  bool _useFullPage = false;

  String get _currentUrl => _useFullPage
      ? widget.item.sourcePageUrl()
      : widget.item.embedUrl(season: widget.season, episode: widget.episode);

  @override
  void initState() {
    super.initState();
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
        const SnackBar(content: Text('Impossible d\'ouvrir le navigateur externe.')),
      );
    }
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
        : 'Saison ${widget.season} • Épisode ${widget.episode}';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.88),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _useFullPage ? 'Lecteur intégré' : 'Ouvrir la page WaveWatch',
            onPressed: () => _reload(fullPage: !_useFullPage),
            icon: Icon(
              _useFullPage ? Icons.play_circle_outline_rounded : Icons.web_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Ouvrir dans le navigateur',
            onPressed: _openInBrowser,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryRed),
                  SizedBox(height: 14),
                  Text(
                    'Chargement du lecteur WaveWatch...',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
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
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13.5),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _reload(fullPage: false),
                          style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Réessayer'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _openInBrowser,
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Navigateur'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

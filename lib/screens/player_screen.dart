import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme/app_theme.dart';
import '../models/media_item.dart';
import '../services/playback_service.dart';
import '../widgets/player_quality_sheet.dart';
import '../widgets/share_screen_modal.dart';
import '../widgets/subtitle_style_sheet.dart';
import 'cast_screen.dart';

enum _AspectMode {
  fit('Ajuster'),
  fill('Remplir'),
  wide('16:9');

  final String label;
  const _AspectMode(this.label);

  _AspectMode get next => switch (this) {
        _AspectMode.fit => _AspectMode.fill,
        _AspectMode.fill => _AspectMode.wide,
        _AspectMode.wide => _AspectMode.fit,
      };
}

class PlayerScreen extends StatefulWidget {
  final MediaItem item;
  final int season;
  final int episode;
  final String? localFilePath;

  const PlayerScreen({
    super.key,
    required this.item,
    this.season = 1,
    this.episode = 1,
    this.localFilePath,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  static const List<double> _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
  static const List<String> _audioOptions = [
    'Français (VF)',
    'VOSTFR',
    'Anglais',
  ];
  static const List<String> _subtitleOptions = [
    'Désactivé',
    'Français',
    'Anglais',
  ];
  static const List<String> _allowedHosts = [
    'wavewatch.bond',
    'wwembed.wavewatch.bond',
  ];

  VideoPlayerController? _videoController;
  WebViewController? _webController;

  bool _isNativeMode = false;
  bool _isLoading = true;
  bool _hasError = false;
  bool _showHud = true;
  bool _isLocked = false;
  bool _showSkipIntro = true;
  bool _isMuted = false;
  bool _isLooping = false;
  _AspectMode _aspectMode = _AspectMode.fit;

  final PlaybackService _playbackService = PlaybackService();
  SubtitleStyleConfig _subtitleStyle = const SubtitleStyleConfig();

  int _blockedRedirects = 0;
  double _playbackSpeed = 1.0;
  String _selectedAudio = 'Français (VF)';
  String _selectedSubtitle = 'Français';
  Timer? _hudTimer;

  // Double-tap seek feedback
  int? _seekFeedbackSeconds;
  bool _seekFeedbackIsForward = true;
  Timer? _seekFeedbackTimer;

  late int _season;
  late int _episode;

  String get _embedUrl =>
      widget.item.embedUrl(season: _season, episode: _episode);

  bool get _hasNextEpisode {
    if (widget.item.type == MediaType.movie) return false;
    if (widget.item.episodes.isNotEmpty) {
      return _episode < widget.item.episodes.length;
    }
    return _episode < 12;
  }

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
    _initPlayer();
    _scheduleHideHud();
  }

  void _initPlayer() {
    final localPath = widget.localFilePath;
    if (localPath != null &&
        localPath.isNotEmpty &&
        !kIsWeb &&
        File(localPath).existsSync()) {
      _isNativeMode = true;
      _initNativeController(VideoPlayerController.file(File(localPath)));
      return;
    }

    if (widget.item.hasDirectStream) {
      _isNativeMode = true;
      _initNativeController(
        VideoPlayerController.networkUrl(
          Uri.parse(widget.item.directStreamUrl!.trim()),
        ),
      );
      return;
    }

    _isNativeMode = false;
    _initContainedWebView();
  }

  Future<void> _initNativeController(VideoPlayerController controller) async {
    await _videoController?.dispose();
    _videoController = controller;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await controller.initialize();
      await controller.setPlaybackSpeed(_playbackSpeed);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      await controller.setLooping(_isLooping);
      await controller.play();
      if (!mounted) return;
      setState(() => _isLoading = false);
      controller.addListener(_onVideoTick);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  void _onVideoTick() {
    if (!mounted) return;
    setState(() {});
  }

  bool _isAllowedHost(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    final host = uri.host.toLowerCase();
    return _allowedHosts
        .any((allowed) => host == allowed || host.endsWith('.$allowed'));
  }

  void _initContainedWebView() {
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (_isAllowedHost(request.url)) {
              return NavigationDecision.navigate;
            }
            if (mounted) {
              setState(() => _blockedRedirects++);
            }
            return NavigationDecision.prevent;
          },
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
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame == true) {
              setState(() {
                _isLoading = false;
                _hasError = true;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_embedUrl));
  }

  void _scheduleHideHud() {
    _hudTimer?.cancel();
    if (_isLocked) return;
    _hudTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && !_isLocked && !_hasError && !_isLoading) {
        setState(() => _showHud = false);
      }
    });
  }

  void _toggleHud() {
    setState(() => _showHud = !_showHud);
    if (_showHud) _scheduleHideHud();
  }

  void _toggleLock() {
    setState(() {
      _isLocked = !_isLocked;
      _showHud = true;
    });
    if (!_isLocked) _scheduleHideHud();
  }

  void _cycleAspectMode() {
    setState(() => _aspectMode = _aspectMode.next);
    _scheduleHideHud();
  }

  Future<void> _toggleLoop() async {
    setState(() => _isLooping = !_isLooping);
    if (_isNativeMode) {
      await _videoController?.setLooping(_isLooping);
    }
    _scheduleHideHud();
  }

  void _handleDoubleTapSeek(int seconds) {
    if (_isLocked || _hasError || _isLoading || !_isNativeMode) return;
    final ctrl = _videoController;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    _seekRelative(seconds);

    final isForward = seconds > 0;
    final cumulative = (_seekFeedbackSeconds != null &&
            _seekFeedbackIsForward == isForward)
        ? _seekFeedbackSeconds! + seconds.abs()
        : seconds.abs();

    setState(() {
      _seekFeedbackIsForward = isForward;
      _seekFeedbackSeconds = cumulative;
    });

    _seekFeedbackTimer?.cancel();
    _seekFeedbackTimer = Timer(const Duration(milliseconds: 750), () {
      if (mounted) {
        setState(() => _seekFeedbackSeconds = null);
      }
    });
  }

  void _retry() {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    if (_isNativeMode) {
      _initPlayer();
    } else {
      _webController?.loadRequest(Uri.parse(_embedUrl));
    }
  }

  void _playNextEpisode() {
    if (!_hasNextEpisode) return;
    setState(() {
      _episode += 1;
      _showSkipIntro = true;
      _isLoading = true;
      _hasError = false;
    });
    if (_isNativeMode) {
      _videoController?.seekTo(Duration.zero);
      _videoController?.play();
      setState(() => _isLoading = false);
    } else {
      _webController?.loadRequest(Uri.parse(_embedUrl));
    }
    _scheduleHideHud();
  }

  void _skipIntro() {
    setState(() => _showSkipIntro = false);
    final ctrl = _videoController;
    if (_isNativeMode && ctrl != null && ctrl.value.isInitialized) {
      final target = ctrl.value.position + const Duration(seconds: 85);
      final max = ctrl.value.duration;
      ctrl.seekTo(target < max ? target : max);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Intro ignorée.')),
      );
    }
  }

  void _seekRelative(int seconds) {
    final ctrl = _videoController;
    if (!_isNativeMode || ctrl == null || !ctrl.value.isInitialized) return;
    final target = ctrl.value.position + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > ctrl.value.duration ? ctrl.value.duration : target);
    ctrl.seekTo(clamped);
    _scheduleHideHud();
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _playbackSpeed = speed);
    if (_isNativeMode) {
      await _videoController?.setPlaybackSpeed(speed);
    }
  }

  Future<void> _toggleMute() async {
    setState(() => _isMuted = !_isMuted);
    if (_isNativeMode) {
      await _videoController?.setVolume(_isMuted ? 0.0 : 1.0);
    }
  }

  void _showSpeedPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Vitesse de lecture',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            ..._speedOptions.map(
              (speed) => ListTile(
                title: Text('${speed}x${speed == 1.0 ? ' (Normal)' : ''}'),
                trailing: speed == _playbackSpeed
                    ? const Icon(Icons.check_rounded, color: AppTheme.primaryRed)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  _setSpeed(speed);
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showAudioSubtitlesPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Audio & Sous-titres',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Audio',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _audioOptions.map((audio) {
                    final selected = audio == _selectedAudio;
                    return ChoiceChip(
                      label: Text(audio),
                      selected: selected,
                      selectedColor: AppTheme.primaryRed,
                      onSelected: (_) {
                        setState(() => _selectedAudio = audio);
                        setModalState(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Sous-titres',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _subtitleOptions.map((sub) {
                    final selected = sub == _selectedSubtitle;
                    return ChoiceChip(
                      label: Text(sub),
                      selected: selected,
                      selectedColor: AppTheme.primaryRed,
                      onSelected: (_) {
                        setState(() => _selectedSubtitle = sub);
                        setModalState(() {});
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$minutes:$seconds';
    return '$minutes:$seconds';
  }

  Widget _buildNativeVideo(VideoPlayerController ctrl) {
    switch (_aspectMode) {
      case _AspectMode.fill:
        final size = ctrl.value.size;
        if (size.width > 0 && size.height > 0) {
          return ClipRect(
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: VideoPlayer(ctrl),
                ),
              ),
            ),
          );
        }
        return Center(
          child: AspectRatio(
            aspectRatio: ctrl.value.aspectRatio,
            child: VideoPlayer(ctrl),
          ),
        );
      case _AspectMode.wide:
        return Center(
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: VideoPlayer(ctrl),
          ),
        );
      case _AspectMode.fit:
        return Center(
          child: AspectRatio(
            aspectRatio: ctrl.value.aspectRatio,
            child: VideoPlayer(ctrl),
          ),
        );
    }
  }

  @override
  void dispose() {
    final ctrl = _videoController;
    if (ctrl != null && ctrl.value.isInitialized) {
      _playbackService.savePosition(
        widget.item.id,
        ctrl.value.position,
        ctrl.value.duration,
      );
    }
    _hudTimer?.cancel();
    _seekFeedbackTimer?.cancel();
    _videoController?.removeListener(_onVideoTick);
    _videoController?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = widget.item.type == MediaType.movie
        ? (_isNativeMode
            ? 'Lecteur intégré • Sans pub'
            : 'Lecture protégée • Anti-redirection')
        : 'Saison $_season • Épisode $_episode';

    final ctrl = _videoController;
    final isInitialized = ctrl != null && ctrl.value.isInitialized;
    final isPlaying = ctrl?.value.isPlaying ?? false;
    final isBuffering = _isNativeMode && (ctrl?.value.isBuffering ?? false);
    final position = ctrl?.value.position ?? Duration.zero;
    final duration = ctrl?.value.duration ?? Duration.zero;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Player surface
          if (_isNativeMode)
            isInitialized ? _buildNativeVideo(ctrl) : const SizedBox.shrink()
          else if (_webController != null)
            WebViewWidget(controller: _webController!),

          // Tap + double-tap left/right seek zones (native mode)
          if (!_hasError)
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _toggleHud,
                    onDoubleTap: _isNativeMode
                        ? () => _handleDoubleTapSeek(-10)
                        : null,
                    child: const SizedBox.expand(),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _toggleHud,
                    onDoubleTap: _isNativeMode
                        ? () => _handleDoubleTapSeek(10)
                        : null,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),

          // Double-tap seek animated feedback badge
          if (_seekFeedbackSeconds != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: _seekFeedbackIsForward
                      ? const Alignment(0.65, 0)
                      : const Alignment(-0.65, 0),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Container(
                      key: ValueKey(
                        '${_seekFeedbackIsForward ? 'f' : 'b'}-$_seekFeedbackSeconds',
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _seekFeedbackIsForward
                                ? Icons.forward_10_rounded
                                : Icons.replay_10_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_seekFeedbackIsForward ? '+' : '-'}$_seekFeedbackSeconds s',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Smooth buffering overlay
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: (!_isLoading && !_hasError && isBuffering) ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 220),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Mise en mémoire tampon...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
                    'Chargement du lecteur intégré...',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),

          // Error view (in-app only, zero external browser redirects)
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
                      'Flux temporairement indisponible',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Aucune redirection externe n\'est autorisée. Vérifiez votre connexion ou réessayez la lecture intégrée.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13.5),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: _retry,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Réessayer'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Retour'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // Top HUD bar
          if (_showHud && !_hasError)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  8,
                  MediaQuery.paddingOf(context).top + 6,
                  12,
                  14,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xDD000000), Colors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_blockedRedirects > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.success.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.shield_rounded,
                              color: AppTheme.success,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$_blockedRedirects bloquée${_blockedRedirects > 1 ? 's' : ''}',
                              style: const TextStyle(
                                color: AppTheme.success,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    IconButton(
                      tooltip: 'Qualité du flux',
                      onPressed: () {
                        PlayerQualitySheet.show(
                          context,
                          currentQuality: 'Auto (Recommandé)',
                          dataSaver: false,
                          onQualitySelected: (q) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Qualité sélectionnée : $q')),
                            );
                          },
                          onDataSaverChanged: (_) {},
                        );
                      },
                      icon: const Icon(
                        Icons.hd_rounded,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Partager QR multi-écrans',
                      onPressed: () {
                        ShareScreenModal.show(
                          context,
                          mediaTitle: widget.item.title,
                          roomCode: 'WF-${widget.item.id.hashCode.abs().remainder(9000) + 1000}',
                          connectedCount: 1,
                        );
                      },
                      icon: const Icon(
                        Icons.qr_code_2_rounded,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Diffuser / Partager mon écran',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CastScreen(
                              mediaTitle: widget.item.title,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.cast_rounded,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      tooltip:
                          _isLocked ? 'Déverrouiller' : 'Verrouiller l\'écran',
                      onPressed: _toggleLock,
                      icon: Icon(
                        _isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                        color: _isLocked ? AppTheme.primaryRed : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Center native transport controls
          if (_showHud &&
              !_isLocked &&
              !_hasError &&
              _isNativeMode &&
              !_isLoading &&
              !isBuffering)
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      padding: const EdgeInsets.all(14),
                    ),
                    onPressed: () => _handleDoubleTapSeek(-10),
                    icon: const Icon(Icons.replay_10_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 24),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      padding: const EdgeInsets.all(18),
                    ),
                    onPressed: () {
                      if (isPlaying) {
                        ctrl?.pause();
                      } else {
                        ctrl?.play();
                      }
                      _scheduleHideHud();
                    },
                    icon: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                  const SizedBox(width: 24),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      padding: const EdgeInsets.all(14),
                    ),
                    onPressed: () => _handleDoubleTapSeek(10),
                    icon: const Icon(Icons.forward_10_rounded,
                        color: Colors.white, size: 30),
                  ),
                ],
              ),
            ),

          // Skip intro pill
          if (_showHud &&
              !_isLocked &&
              _showSkipIntro &&
              !_hasError &&
              !_isLoading)
            Positioned(
              right: 16,
              bottom: 112,
              child: OutlinedButton(
                onPressed: _skipIntro,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.72),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Passer l\'intro',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),

          // Bottom HUD bar
          if (_showHud && !_isLocked && !_hasError)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  14,
                  18,
                  14,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xE6000000), Colors.transparent],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isNativeMode && duration.inMilliseconds > 0)
                      Row(
                        children: [
                          Text(
                            _formatDuration(position),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11.5),
                          ),
                          Expanded(
                            child: Slider(
                              value: position.inMilliseconds
                                  .clamp(0, duration.inMilliseconds)
                                  .toDouble(),
                              min: 0,
                              max: duration.inMilliseconds.toDouble(),
                              activeColor: AppTheme.primaryRed,
                              inactiveColor: Colors.white24,
                              onChanged: (v) {
                                ctrl?.seekTo(Duration(milliseconds: v.round()));
                              },
                            ),
                          ),
                          Text(
                            _formatDuration(duration),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11.5),
                          ),
                        ],
                      ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: _showSpeedPicker,
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          icon: const Icon(Icons.speed_rounded, size: 19),
                          label: Text('${_playbackSpeed}x'),
                        ),
                        TextButton.icon(
                          onPressed: _showAudioSubtitlesPicker,
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          icon: const Icon(Icons.subtitles_rounded, size: 19),
                          label: const Text('Audio & ST'),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            SubtitleStyleSheet.show(
                              context,
                              current: _subtitleStyle,
                              onChanged: (cfg) {
                                setState(() => _subtitleStyle = cfg);
                              },
                            );
                          },
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          icon: const Icon(Icons.text_fields_rounded, size: 19),
                          label: const Text('Style ST'),
                        ),
                        if (_isNativeMode) ...[
                          TextButton.icon(
                            onPressed: _cycleAspectMode,
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.white),
                            icon:
                                const Icon(Icons.aspect_ratio_rounded, size: 19),
                            label: Text(_aspectMode.label),
                          ),
                          TextButton.icon(
                            onPressed: _toggleLoop,
                            style: TextButton.styleFrom(
                              foregroundColor: _isLooping
                                  ? AppTheme.primaryRed
                                  : Colors.white,
                            ),
                            icon: Icon(
                              _isLooping
                                  ? Icons.repeat_one_rounded
                                  : Icons.repeat_rounded,
                              size: 19,
                            ),
                            label: const Text('Répéter'),
                          ),
                          TextButton.icon(
                            onPressed: _toggleMute,
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.white),
                            icon: Icon(
                              _isMuted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              size: 19,
                            ),
                            label: Text(_isMuted ? 'Muet' : 'Son'),
                          ),
                        ],
                        if (_hasNextEpisode)
                          TextButton.icon(
                            onPressed: _playNextEpisode,
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.white),
                            icon: const Icon(Icons.skip_next_rounded, size: 20),
                            label: const Text('Épisode suivant'),
                          ),
                        TextButton.icon(
                          onPressed: _retry,
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white70),
                          icon: const Icon(Icons.refresh_rounded, size: 19),
                          label: const Text('Recharger'),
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

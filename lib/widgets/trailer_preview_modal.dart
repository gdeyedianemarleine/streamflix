import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';

class TrailerPreviewModal extends StatefulWidget {
  final List<MediaItem> items;
  final int initialIndex;
  final ValueChanged<MediaItem> onWatch;
  final ValueChanged<MediaItem>? onShare;

  const TrailerPreviewModal({
    super.key,
    required this.items,
    this.initialIndex = 0,
    required this.onWatch,
    this.onShare,
  });

  static Future<void> show(
    BuildContext context, {
    required List<MediaItem> items,
    int initialIndex = 0,
    required ValueChanged<MediaItem> onWatch,
    ValueChanged<MediaItem>? onShare,
  }) {
    if (items.isEmpty) return Future.value();
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fermer l\'aperçu',
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => TrailerPreviewModal(
        items: items,
        initialIndex: initialIndex.clamp(0, items.length - 1),
        onWatch: onWatch,
        onShare: onShare,
      ),
      transitionBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<TrailerPreviewModal> createState() => _TrailerPreviewModalState();
}

class _TrailerPreviewModalState extends State<TrailerPreviewModal> {
  late final PageController _pageController;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleShare(MediaItem item) {
    if (widget.onShare != null) {
      widget.onShare!(item);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lien de « ${item.title} » copié pour le partage.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              final inMyList = appState.isInMyList(item.id);
              return _PreviewPage(
                item: item,
                isMuted: _isMuted,
                isInMyList: inMyList,
                onToggleMute: () => setState(() => _isMuted = !_isMuted),
                onToggleMyList: () => appState.toggleMyList(item),
                onWatch: () {
                  Navigator.of(context).pop();
                  widget.onWatch(item);
                },
                onShare: () => _handleShare(item),
              );
            },
          ),
          // Top bar overlay
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, color: AppTheme.primaryRed, size: 16),
                        SizedBox(width: 4),
                        Text(
                          'Clips rapides',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.58),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: _isMuted ? 'Activer le son' : 'Couper le son',
                    onPressed: () => setState(() => _isMuted = !_isMuted),
                    icon: Icon(
                      _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.58),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 22),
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

class _PreviewPage extends StatelessWidget {
  final MediaItem item;
  final bool isMuted;
  final bool isInMyList;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleMyList;
  final VoidCallback onWatch;
  final VoidCallback onShare;

  const _PreviewPage({
    required this.item,
    required this.isMuted,
    required this.isInMyList,
    required this.onToggleMute,
    required this.onToggleMyList,
    required this.onWatch,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.backdropUrl.isNotEmpty ? item.backdropUrl : item.posterUrl;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Background visual
        if (imageUrl.isNotEmpty)
          CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: AppTheme.surface),
            errorWidget: (_, __, ___) => _FallbackBackdrop(title: item.title),
          )
        else
          _FallbackBackdrop(title: item.title),

        // Cinematic dark gradient scrims
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x990D0D0F),
                Color(0x1A0D0D0F),
                Color(0xAA0D0D0F),
                Color(0xF50D0D0F),
              ],
              stops: [0.0, 0.28, 0.65, 1.0],
            ),
          ),
        ),

        // Center subtle play hint
        Center(
          child: GestureDetector(
            onTap: onWatch,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.48),
                border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),
        ),

        // Right-side vertical quick actions (TikTok / Fast Laughs style)
        Positioned(
          right: 14,
          bottom: 118,
          child: Column(
            children: [
              _SideIconButton(
                icon: isInMyList ? Icons.check_rounded : Icons.add_rounded,
                label: isInMyList ? 'Ajouté' : 'Ma Liste',
                active: isInMyList,
                onTap: onToggleMyList,
              ),
              const SizedBox(height: 18),
              _SideIconButton(
                icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                label: isMuted ? 'Muet' : 'Son',
                active: !isMuted,
                onTap: onToggleMute,
              ),
              const SizedBox(height: 18),
              _SideIconButton(
                icon: Icons.share_rounded,
                label: 'Partager',
                onTap: onShare,
              ),
            ],
          ),
        ),

        // Bottom info overlay
        Positioned(
          left: 18,
          right: 84,
          bottom: 34,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        item.type.labelFr.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: AppTheme.gold, size: 15),
                        const SizedBox(width: 3),
                        Text(
                          item.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${item.year} • ${item.duration}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.synopsis,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                if (item.genres.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: item.genres
                        .take(3)
                        .map(
                          (genre) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              genre,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: onWatch,
                        icon: const Icon(Icons.play_arrow_rounded, size: 22),
                        label: const Text(
                          'Regarder',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: onToggleMyList,
                        icon: Icon(
                          isInMyList ? Icons.check_rounded : Icons.add_rounded,
                          size: 20,
                        ),
                        label: Text(
                          isInMyList ? 'Dans Ma Liste' : 'Ma Liste',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SideIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SideIconButton({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? AppTheme.primaryRed.withValues(alpha: 0.9)
                  : Colors.black.withValues(alpha: 0.55),
              border: Border.all(
                color: active
                    ? AppTheme.primaryRed
                    : Colors.white.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black, blurRadius: 6)],
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackBackdrop extends StatelessWidget {
  final String title;

  const _FallbackBackdrop({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B131C), AppTheme.background],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white24,
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

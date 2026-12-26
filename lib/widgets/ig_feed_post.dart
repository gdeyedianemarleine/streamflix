import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/media_item.dart';

class IgFeedPost extends StatefulWidget {
  final MediaItem item;
  final bool isLiked;
  final bool isSaved;
  final VoidCallback onPlay;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onInfo;
  final VoidCallback onShare;

  const IgFeedPost({
    super.key,
    required this.item,
    required this.isLiked,
    required this.isSaved,
    required this.onPlay,
    required this.onLike,
    required this.onSave,
    required this.onInfo,
    required this.onShare,
  });

  @override
  State<IgFeedPost> createState() => _IgFeedPostState();
}

class _IgFeedPostState extends State<IgFeedPost> {
  bool _showHeartBurst = false;
  int _burstToken = 0;

  void _handleDoubleTap() {
    if (!widget.isLiked) {
      widget.onLike();
    }
    final token = ++_burstToken;
    setState(() => _showHeartBurst = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted || token != _burstToken) return;
      setState(() => _showHeartBurst = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final imageUrl =
        item.backdropUrl.isNotEmpty ? item.backdropUrl : item.posterUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Post header
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onInfo,
                child: Container(
                  width: 38,
                  height: 38,
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.storyGradient,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.background,
                    ),
                    child: ClipOval(
                      child: item.posterUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: item.posterUrl,
                              memCacheWidth: 120,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: AppTheme.surfaceElevated,
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: AppTheme.surfaceElevated,
                                child: const Icon(
                                  Icons.movie_rounded,
                                  color: AppTheme.textMuted,
                                  size: 16,
                                ),
                              ),
                            )
                          : Container(
                              color: AppTheme.surfaceElevated,
                              child: const Icon(
                                Icons.movie_rounded,
                                color: AppTheme.textMuted,
                                size: 16,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: widget.onInfo,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${item.year} • ${item.type.labelFr}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: Text(
                  item.quality,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Détails',
                onPressed: widget.onInfo,
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppTheme.textPrimary,
                  size: 22,
                ),
              ),
            ],
          ),
        ),

        // Full-width crisp backdrop with double-tap Heart burst
        GestureDetector(
          onDoubleTap: _handleDoubleTap,
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: imageUrl,
                    memCacheWidth: 900,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AppTheme.surface,
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: AppTheme.surface,
                      child: const Icon(
                        Icons.broken_image_rounded,
                        color: AppTheme.textMuted,
                        size: 38,
                      ),
                    ),
                  )
                else
                  Container(
                    color: AppTheme.surface,
                    child: const Icon(
                      Icons.movie_rounded,
                      color: AppTheme.textMuted,
                      size: 42,
                    ),
                  ),
                // Subtle bottom vignette for crisp contrast
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Color(0x55000000),
                      ],
                    ),
                  ),
                ),
                // Double-tap Heart burst overlay
                IgnorePointer(
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: _showHeartBurst ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: AnimatedScale(
                        scale: _showHeartBurst ? 1.15 : 0.5,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.elasticOut,
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                          size: 92,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Action icon bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            children: [
              IconButton(
                tooltip: widget.isLiked ? 'Je n\'aime plus' : 'J\'aime',
                onPressed: widget.onLike,
                icon: Icon(
                  widget.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: widget.isLiked
                      ? AppTheme.primaryRed
                      : AppTheme.textPrimary,
                  size: 26,
                ),
              ),
              IconButton(
                tooltip: 'Regarder',
                onPressed: widget.onPlay,
                icon: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppTheme.textPrimary,
                  size: 26,
                ),
              ),
              IconButton(
                tooltip: 'Partager',
                onPressed: widget.onShare,
                icon: const Icon(
                  Icons.send_rounded,
                  color: AppTheme.textPrimary,
                  size: 23,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: widget.isSaved
                    ? 'Retirer de Ma Liste'
                    : 'Ajouter à Ma Liste',
                onPressed: widget.onSave,
                icon: Icon(
                  widget.isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: widget.isSaved
                      ? AppTheme.textPrimary
                      : AppTheme.textPrimary,
                  size: 26,
                ),
              ),
            ],
          ),
        ),

        // Metrics, caption & primary watch pill
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Note ${item.rating.toStringAsFixed(1)} • ${item.quality} • ${item.language}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              GestureDetector(
                onTap: widget.onInfo,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.synopsis,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'plus',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: widget.onPlay,
                  icon: const Icon(Icons.play_arrow_rounded, size: 21),
                  label: const Text(
                    'Regarder maintenant',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        const Divider(height: 1, thickness: 0.8, color: AppTheme.divider),
      ],
    );
  }
}

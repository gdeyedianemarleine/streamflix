import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/media_item.dart';

class IgStoriesRow extends StatelessWidget {
  final List<MediaItem> items;
  final ValueChanged<MediaItem> onStoryTap;

  const IgStoriesRow({
    super.key,
    required this.items,
    required this.onStoryTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          final String? badgeLabel = index == 0
              ? 'LIVE'
              : (index == 1 || index == 2 ? 'TOP' : null);
          final Color badgeColor =
              index == 0 ? AppTheme.primaryRed : const Color(0xFFDD2A7B);

          return GestureDetector(
            onTap: () => onStoryTap(item),
            child: SizedBox(
              width: 74,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        padding: const EdgeInsets.all(2.8),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppTheme.storyGradient,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2.4),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.background,
                          ),
                          child: ClipOval(
                            child: item.posterUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: item.posterUrl,
                                    memCacheWidth: 200,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    placeholder: (_, __) => Container(
                                      color: AppTheme.surfaceElevated,
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      color: AppTheme.surfaceElevated,
                                      child: const Icon(
                                        Icons.movie_rounded,
                                        color: AppTheme.textMuted,
                                        size: 24,
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: AppTheme.surfaceElevated,
                                    child: const Icon(
                                      Icons.movie_rounded,
                                      color: AppTheme.textMuted,
                                      size: 24,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      if (badgeLabel != null)
                        Positioned(
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.8,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: AppTheme.background,
                                width: 1.8,
                              ),
                            ),
                            child: Text(
                              badgeLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

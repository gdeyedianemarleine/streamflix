import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import 'media_card.dart';

class MediaCarousel extends StatelessWidget {
  final String title;
  final List<MediaItem> items;
  final ValueChanged<MediaItem> onItemTap;
  final VoidCallback? onSeeAll;

  const MediaCarousel({
    super.key,
    required this.title,
    required this.items,
    required this.onItemTap,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final pad = Responsive.horizontalPadding(context);
    final cardWidth = Responsive.posterCardWidth(context);
    final rowHeight = cardWidth * 1.48 + 40;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19),
                ),
              ),
              if (onSeeAll != null)
                TextButton.icon(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  icon: const Text('Voir tout', style: TextStyle(fontSize: 13)),
                  label: const Icon(Icons.chevron_right_rounded, size: 18),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: rowHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pad),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return MediaCard(
                item: item,
                width: cardWidth,
                onTap: () => onItemTap(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

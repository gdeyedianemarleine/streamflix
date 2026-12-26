import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import 'media_card.dart';

class MediaCarousel extends StatefulWidget {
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
  State<MediaCarousel> createState() => _MediaCarouselState();
}

class _MediaCarouselState extends State<MediaCarousel> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final target = (position.pixels + delta)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final pad = Responsive.horizontalPadding(context);
    final cardWidth = Responsive.posterCardWidth(context);
    final rowHeight = cardWidth * 1.48 + 40;
    final showScrollButtons = !Responsive.isMobile(context) && widget.items.length > 2;
    final scrollStep = (cardWidth + 12) * 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19),
                ),
              ),
              if (widget.onSeeAll != null)
                TextButton.icon(
                  onPressed: widget.onSeeAll,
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
          child: Stack(
            children: [
              ListView.separated(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pad),
                itemCount: widget.items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = widget.items[index];
                  return MediaCard(
                    item: item,
                    width: cardWidth,
                    onTap: () => widget.onItemTap(item),
                  );
                },
              ),
              if (showScrollButtons) ...[
                Positioned(
                  left: 8,
                  top: 0,
                  bottom: 36,
                  child: Center(
                    child: _CarouselNavButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Précédent',
                      onTap: () => _scrollBy(-scrollStep),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: 36,
                  child: Center(
                    child: _CarouselNavButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Suivant',
                      onTap: () => _scrollBy(scrollStep),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CarouselNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CarouselNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTheme.background.withValues(alpha: 0.78),
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white24),
        ),
        elevation: 4,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: AppTheme.textPrimary, size: 24),
          ),
        ),
      ),
    );
  }
}

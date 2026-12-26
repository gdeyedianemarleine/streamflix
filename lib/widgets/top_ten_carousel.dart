import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';

class TopTenCarousel extends StatelessWidget {
  final String title;
  final List<MediaItem> items;
  final ValueChanged<MediaItem> onItemTap;

  const TopTenCarousel({
    super.key,
    required this.title,
    required this.items,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final topItems = items.take(10).toList();
    if (topItems.isEmpty) return const SizedBox.shrink();

    final hPad = Responsive.horizontalPadding(context);
    final isDesktop = Responsive.isDesktop(context);
    final posterWidth = isDesktop ? 142.0 : 114.0;
    final itemHeight = isDesktop ? 214.0 : 176.0;
    final rankFontSize = isDesktop ? 128.0 : 108.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'TOP 10',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: isDesktop ? 22 : 18,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: itemHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad),
            itemCount: topItems.length,
            separatorBuilder: (_, __) => SizedBox(width: isDesktop ? 20 : 14),
            itemBuilder: (context, index) {
              final item = topItems[index];
              final rank = index + 1;
              return _TopTenTile(
                rank: rank,
                item: item,
                posterWidth: posterWidth,
                height: itemHeight,
                rankFontSize: rankFontSize,
                onTap: () => onItemTap(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TopTenTile extends StatefulWidget {
  final int rank;
  final MediaItem item;
  final double posterWidth;
  final double height;
  final double rankFontSize;
  final VoidCallback onTap;

  const _TopTenTile({
    required this.rank,
    required this.item,
    required this.posterWidth,
    required this.height,
    required this.rankFontSize,
    required this.onTap,
  });

  @override
  State<_TopTenTile> createState() => _TopTenTileState();
}

class _TopTenTileState extends State<_TopTenTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final rankText = '${widget.rank}';
    final leftReserve = widget.rank >= 10 ? 78.0 : 54.0;
    final totalWidth = widget.posterWidth + leftReserve;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: SizedBox(
          width: totalWidth,
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Oversized Netflix-style outlined rank number
              Positioned(
                left: 0,
                bottom: -14,
                child: _OutlinedRankNumber(
                  text: rankText,
                  fontSize: widget.rankFontSize,
                ),
              ),
              // Poster card overlapping the right edge of the rank number
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: widget.posterWidth,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.item.posterUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: widget.item.posterUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: AppTheme.surface),
                          errorWidget: (_, __, ___) => _PosterFallback(title: widget.item.title),
                        )
                      else
                        _PosterFallback(title: widget.item.title),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Color(0x00000000),
                              Color(0xC2000000),
                            ],
                            stops: [0.0, 0.58, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 8,
                        child: Text(
                          widget.item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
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
      ),
    );
  }
}

class _OutlinedRankNumber extends StatelessWidget {
  final String text;
  final double fontSize;

  const _OutlinedRankNumber({
    required this.text,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final letterSpacing = text.length > 1 ? -14.0 : -4.0;
    return Stack(
      children: [
        // Outer crisp grey/white stroke
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            height: 0.9,
            letterSpacing: letterSpacing,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.5
              ..color = const Color(0xFFB5B5BE),
          ),
        ),
        // Solid dark interior matching background
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            height: 0.9,
            letterSpacing: letterSpacing,
            color: AppTheme.background,
          ),
        ),
      ],
    );
  }
}

class _PosterFallback extends StatelessWidget {
  final String title;

  const _PosterFallback({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B1B2E), AppTheme.surface],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(10),
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

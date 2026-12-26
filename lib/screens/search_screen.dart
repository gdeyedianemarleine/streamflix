import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';
import 'detail_screen.dart';

enum _ExploreTypeFilter {
  all('Tout'),
  movies('Films'),
  series('Séries'),
  anime('Animes');

  final String label;
  const _ExploreTypeFilter(this.label);

  bool matches(MediaItem item) {
    switch (this) {
      case _ExploreTypeFilter.all:
        return true;
      case _ExploreTypeFilter.movies:
        return item.type == MediaType.movie;
      case _ExploreTypeFilter.series:
        return item.type == MediaType.series;
      case _ExploreTypeFilter.anime:
        return item.type == MediaType.anime;
    }
  }
}

enum _ExploreSort {
  relevance('Pertinence'),
  rating('Mieux notés'),
  recent('Plus récents');

  final String label;
  const _ExploreSort(this.label);
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  _ExploreTypeFilter _selectedType = _ExploreTypeFilter.all;
  _ExploreSort _selectedSort = _ExploreSort.relevance;

  static const _trendingTags = [
    'Avengers',
    'Dune',
    'Spider-Man',
    'Dexter',
    'Harry Potter',
    'Jujutsu Kaisen',
    'Bleach',
    'Pokémon',
    'Science-Fiction',
    'Anime',
    '2026',
  ];

  void _onChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      context.read<AppState>().performSearch(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {});
    context.read<AppState>().performSearch('');
  }

  void _applyTag(String tag) {
    _debounce?.cancel();
    _controller.text = tag;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: tag.length),
    );
    setState(() {});
    _focusNode.unfocus();
    context.read<AppState>().performSearch(tag);
  }

  int _exploreCrossAxisCount(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1200) return 6;
    if (w >= 900) return 5;
    if (w >= 600) return 4;
    return 3;
  }

  List<MediaItem> _applyFiltersAndSort(List<MediaItem> source) {
    final filtered = source.where(_selectedType.matches).toList();
    switch (_selectedSort) {
      case _ExploreSort.relevance:
        return filtered;
      case _ExploreSort.rating:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
        return filtered;
      case _ExploreSort.recent:
        filtered.sort((a, b) {
          final byYear = b.year.compareTo(a.year);
          return byYear != 0 ? byYear : b.rating.compareTo(a.rating);
        });
        return filtered;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final hasQuery = state.searchQuery.trim().isNotEmpty;
    final rawResults = hasQuery ? state.searchResults : state.allMedia;
    final results = _applyFiltersAndSort(rawResults);
    final columns = _exploreCrossAxisCount(context);
    final resultLabel =
        '${results.length} résultat${results.length > 1 ? 's' : ''}';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _ExploreSearchBar(
                      controller: _controller,
                      focusNode: _focusNode,
                      onChanged: _onChanged,
                      onClear: _clearSearch,
                      onSubmitted: (value) {
                        _debounce?.cancel();
                        context.read<AppState>().performSearch(value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Text(
                      resultLabel,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ..._ExploreTypeFilter.values.map((filter) {
                    final selected = _selectedType == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _ExplorePillChip(
                        label: filter.label,
                        selected: selected,
                        activeColor: AppTheme.primaryRed,
                        onTap: () => setState(() => _selectedType = filter),
                      ),
                    );
                  }),
                  Container(
                    width: 1,
                    height: 20,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    color: AppTheme.divider,
                  ),
                  ..._ExploreSort.values.map((sort) {
                    final selected = _selectedSort == sort;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _ExplorePillChip(
                        label: sort.label,
                        selected: selected,
                        activeColor: Colors.white,
                        activeTextColor: Colors.black,
                        icon: sort == _ExploreSort.rating
                            ? Icons.star_rounded
                            : sort == _ExploreSort.recent
                                ? Icons.schedule_rounded
                                : Icons.auto_awesome_rounded,
                        onTap: () => setState(() => _selectedSort = sort),
                      ),
                    );
                  }),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: _controller.text.trim().isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: SizedBox(
                        height: 32,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _trendingTags.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (_, index) {
                            final tag = _trendingTags[index];
                            return InkWell(
                              onTap: () => _applyTag(tag),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.trending_up_rounded,
                                      size: 13,
                                      color: AppTheme.primaryRed,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      tag,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    )
                  : const SizedBox(height: 8),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: state.isSearching
                    ? const Center(
                        key: ValueKey('loading'),
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryRed,
                          strokeWidth: 2.5,
                        ),
                      )
                    : results.isEmpty
                        ? _EmptyExploreState(
                            key: const ValueKey('empty'),
                            query: state.searchQuery.trim(),
                            onReset: () {
                              setState(() {
                                _selectedType = _ExploreTypeFilter.all;
                                _selectedSort = _ExploreSort.relevance;
                              });
                              _clearSearch();
                            },
                          )
                        : GridView.builder(
                            key: ValueKey(
                              '${_selectedType.name}_${_selectedSort.name}_${state.searchQuery.trim()}_${results.length}',
                            ),
                            padding: const EdgeInsets.only(bottom: 24),
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              childAspectRatio: 1 / 1.25,
                              crossAxisSpacing: 2,
                              mainAxisSpacing: 2,
                            ),
                            itemCount: results.length,
                            itemBuilder: (context, index) {
                              final item = results[index];
                              return _ExploreGridTile(
                                item: item,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => DetailScreen(item: item),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  const _ExploreSearchBar({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 14,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          hintText: 'Rechercher films, séries, animés...',
          hintStyle: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 13.5,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppTheme.textMuted,
            size: 20,
          ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 40, minHeight: 40),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.cancel_rounded,
                    color: AppTheme.textMuted,
                    size: 18,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: onClear,
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        ),
      ),
    );
  }
}

class _ExplorePillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeTextColor;
  final IconData? icon;
  final VoidCallback onTap;

  const _ExplorePillChip({
    required this.label,
    required this.selected,
    required this.activeColor,
    this.activeTextColor = Colors.white,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: selected ? activeTextColor : AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? activeTextColor : AppTheme.textSecondary,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreGridTile extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onTap;

  const _ExploreGridTile({
    required this.item,
    required this.onTap,
  });

  IconData get _typeIcon {
    switch (item.type) {
      case MediaType.movie:
        return Icons.movie_rounded;
      case MediaType.series:
        return Icons.tv_rounded;
      case MediaType.anime:
        return Icons.auto_awesome_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: item.posterUrl,
              memCacheWidth: 420,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: AppTheme.surface,
              ),
              errorWidget: (_, __, ___) => Container(
                color: AppTheme.surfaceElevated,
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _typeIcon,
                      color: AppTheme.textMuted,
                      size: 26,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.55, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.25),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.82),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _typeIcon,
                  color: Colors.white,
                  size: 13,
                ),
              ),
            ),
            Positioned(
              left: 6,
              right: 6,
              bottom: 6,
              child: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyExploreState extends StatelessWidget {
  final String query;
  final VoidCallback onReset;

  const _EmptyExploreState({
    super.key,
    required this.query,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: const Icon(
                Icons.search_off_rounded,
                color: AppTheme.textMuted,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              query.isEmpty
                  ? 'Aucun titre dans cette catégorie.'
                  : 'Aucun résultat pour « $query »',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Essayez un autre mot-clé, un genre ou une année.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réinitialiser'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryRed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

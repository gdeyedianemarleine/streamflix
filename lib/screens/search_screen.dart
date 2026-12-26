import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../providers/app_state.dart';
import '../widgets/media_card.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  static const _quickTags = [
    'Avengers',
    'Dune',
    'Spider-Man',
    'Dexter',
    'Jujutsu',
    'Bleach',
    'Science-Fiction',
    'Anime',
  ];

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      context.read<AppState>().performSearch(value);
    });
  }

  void _applyTag(String tag) {
    _controller.text = tag;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: tag.length),
    );
    context.read<AppState>().performSearch(tag);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pad = Responsive.horizontalPadding(context);
    final columns = Responsive.gridCrossAxisCount(context);
    final results = state.searchQuery.trim().isEmpty
        ? state.allMedia
        : state.searchResults;

    return Scaffold(
      appBar: AppBar(title: const Text('Rechercher')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher un film, une série, un anime...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textMuted),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted),
                        onPressed: () {
                          _controller.clear();
                          context.read<AppState>().performSearch('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: pad),
              itemCount: _quickTags.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final tag = _quickTags[index];
                return ActionChip(
                  label: Text(tag),
                  backgroundColor: AppTheme.surface,
                  labelStyle: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
                  onPressed: () => _applyTag(tag),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (state.isSearching)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.primaryRed),
              ),
            )
          else if (results.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  'Aucun résultat trouvé.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 15),
                ),
              ),
            )
          else
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  childAspectRatio: 0.58,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                ),
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final item = results[index];
                  return MediaCard(
                    item: item,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

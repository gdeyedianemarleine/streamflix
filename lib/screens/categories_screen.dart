import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';
import '../widgets/media_card.dart';
import 'detail_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  static const List<String> _typeOptions = ['Tout', 'Films', 'Séries', 'Animes'];
  static const List<String> _languageOptions = ['Toutes', 'VF', 'VOSTFR', 'MULTI'];
  static const List<String> _sortOptions = [
    'Tendances',
    'Mieux notés',
    'Plus récents',
    'A → Z',
  ];

  String _selectedType = 'Tout';
  String _selectedLanguage = 'Toutes';
  String _selectedGenre = 'Tout';
  String _selectedSort = 'Tendances';

  bool get _hasActiveFilters =>
      _selectedType != 'Tout' ||
      _selectedLanguage != 'Toutes' ||
      _selectedGenre != 'Tout' ||
      _selectedSort != 'Tendances';

  void _resetFilters() {
    setState(() {
      _selectedType = 'Tout';
      _selectedLanguage = 'Toutes';
      _selectedGenre = 'Tout';
      _selectedSort = 'Tendances';
    });
  }

  List<MediaItem> _applyFilters(List<MediaItem> source) {
    final filtered = source.where((item) {
      final matchesType = switch (_selectedType) {
        'Films' => item.type == MediaType.movie,
        'Séries' => item.type == MediaType.series,
        'Animes' => item.type == MediaType.anime,
        _ => true,
      };
      if (!matchesType) return false;

      if (_selectedLanguage != 'Toutes') {
        final lang = item.language.toUpperCase();
        if (!lang.contains(_selectedLanguage)) return false;
      }

      if (_selectedGenre != 'Tout' && !item.genres.contains(_selectedGenre)) {
        return false;
      }

      return true;
    }).toList();

    switch (_selectedSort) {
      case 'Mieux notés':
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'Plus récents':
        filtered.sort((a, b) => b.year.compareTo(a.year));
        break;
      case 'A → Z':
        filtered.sort((a, b) => a.title.compareTo(b.title));
        break;
      default:
        // Tendances : favorise les titres mis en avant puis la note
        filtered.sort((a, b) {
          if (a.isFeatured != b.isFeatured) {
            return a.isFeatured ? -1 : 1;
          }
          return b.rating.compareTo(a.rating);
        });
    }

    return filtered;
  }

  void _openDetail(MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final genres = appState.availableGenres;
    final items = _applyFilters(appState.allMedia);
    final pad = Responsive.horizontalPadding(context);
    final crossAxisCount = Responsive.gridCrossAxisCount(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Parcourir & Filtres'),
        actions: [
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réinitialiser'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.primaryRed),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type selector
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _typeOptions.map((type) {
                        final selected = _selectedType == type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(type),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedType = type),
                            selectedColor: AppTheme.primaryRed,
                            backgroundColor: AppTheme.surfaceElevated,
                            labelStyle: TextStyle(
                              color:
                                  selected ? Colors.white : AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide.none,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Language + Sort row
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _languageOptions.map((lang) {
                              final selected = _selectedLanguage == lang;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilterChip(
                                  label: Text(
                                    lang,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  selected: selected,
                                  showCheckmark: false,
                                  onSelected: (_) =>
                                      setState(() => _selectedLanguage = lang),
                                  selectedColor: AppTheme.accentPurple,
                                  backgroundColor: AppTheme.surface,
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: selected
                                        ? AppTheme.accentPurple
                                        : AppTheme.divider,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.divider),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedSort,
                            dropdownColor: AppTheme.surfaceElevated,
                            icon: const Icon(
                              Icons.sort_rounded,
                              color: AppTheme.textSecondary,
                              size: 18,
                            ),
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                            items: _sortOptions
                                .map(
                                  (option) => DropdownMenuItem(
                                    value: option,
                                    child: Text(option),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedSort = value);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Genres
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: genres.map((genre) {
                        final selected = _selectedGenre == genre;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              genre,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedGenre = genre),
                            selectedColor: Colors.white,
                            backgroundColor: AppTheme.surface,
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.black
                                  : AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: selected ? Colors.white : AppTheme.divider,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${items.length} titre${items.length > 1 ? 's' : ''} trouvé${items.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_selectedSort != 'Tendances')
                        Text(
                          'Tri : $_selectedSort',
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.filter_alt_off_rounded,
                        color: AppTheme.textMuted,
                        size: 52,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Aucun résultat pour ces filtres',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Essayez une autre combinaison de type, langue ou genre.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Réinitialiser les filtres'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 28),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.62,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    return MediaCard(
                      item: item,
                      onTap: () => _openDetail(item),
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

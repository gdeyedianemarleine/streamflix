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
  static const List<String> _languageOptions = [
    'Toutes',
    'VF',
    'VOSTFR',
    'MULTI',
  ];
  static const List<String> _sortOptions = [
    'Tendances',
    'Mieux notés',
    'Plus récents',
    'A → Z',
  ];

  String _selectedType = 'Tout';
  String _selectedYear = 'Toutes';
  String _selectedLanguage = 'Toutes';
  String _selectedGenre = 'Tout';
  String _selectedSort = 'Tendances';

  bool get _hasActiveFilters =>
      _selectedType != 'Tout' ||
      _selectedYear != 'Toutes' ||
      _selectedLanguage != 'Toutes' ||
      _selectedGenre != 'Tout' ||
      _selectedSort != 'Tendances';

  void _resetFilters() {
    setState(() {
      _selectedType = 'Tout';
      _selectedYear = 'Toutes';
      _selectedLanguage = 'Toutes';
      _selectedGenre = 'Tout';
      _selectedSort = 'Tendances';
    });
  }

  List<String> _availableYears(List<MediaItem> source) {
    final years = source
        .map((item) => item.year)
        .where((y) => y > 0)
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return ['Toutes', ...years.map((y) => y.toString())];
  }

  List<MediaItem> _applyFilters(List<MediaItem> source) {
    final selectedYearInt =
        _selectedYear == 'Toutes' ? null : int.tryParse(_selectedYear);

    final filtered = source.where((item) {
      final matchesType = switch (_selectedType) {
        'Films' => item.type == MediaType.movie,
        'Séries' => item.type == MediaType.series,
        'Animes' => item.type == MediaType.anime,
        _ => true,
      };
      if (!matchesType) return false;

      if (selectedYearInt != null && item.year != selectedYearInt) {
        return false;
      }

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
        filtered.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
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
    final years = _availableYears(appState.allMedia);
    final effectiveYear =
        years.contains(_selectedYear) ? _selectedYear : 'Toutes';
    final items = _applyFilters(appState.allMedia);
    final pad = Responsive.horizontalPadding(context);
    final crossAxisCount = Responsive.gridCrossAxisCount(context);

    final filterKey = ValueKey(
      '$_selectedType|$effectiveYear|$_selectedLanguage|$_selectedGenre|$_selectedSort|${items.length}',
    );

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
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 10),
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
                            color: selected
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide.none,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                // Year + Sort dropdown row
                Row(
                  children: [
                    Expanded(
                      child: _FilterDropdown(
                        icon: Icons.calendar_today_rounded,
                        label: 'Année',
                        value: effectiveYear,
                        items: years,
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedYear = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FilterDropdown(
                        icon: Icons.sort_rounded,
                        label: 'Tri',
                        value: _selectedSort,
                        items: _sortOptions,
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedSort = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Language chips
                SingleChildScrollView(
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
                const SizedBox(height: 10),
                // Genres chips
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
                const SizedBox(height: 12),
                // Live result count badge + active sort summary
                Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.94, end: 1.0)
                              .animate(anim),
                          child: child,
                        ),
                      ),
                      child: Container(
                        key: ValueKey(items.length),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.primaryRed.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.movie_filter_rounded,
                              size: 13,
                              color: AppTheme.primaryRed,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${items.length} titre${items.length > 1 ? 's' : ''}',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (effectiveYear != 'Toutes')
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          effectiveYear,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: child,
              ),
              child: items.isEmpty
                  ? Center(
                      key: const ValueKey('empty-state'),
                      child: SingleChildScrollView(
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
                              'Essayez une autre combinaison de type, année, langue ou genre.',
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
                    )
                  : GridView.builder(
                      key: filterKey,
                      padding: EdgeInsets.fromLTRB(pad, 2, pad, 28),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.62,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return MediaCard(
                          item: item,
                          onTap: () => _openDetail(item),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.icon,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 15),
          const SizedBox(width: 6),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: value,
                dropdownColor: AppTheme.surfaceElevated,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.textSecondary,
                  size: 18,
                ),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
                items: items
                    .map(
                      (option) => DropdownMenuItem(
                        value: option,
                        child: Text(
                          '$label : $option',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

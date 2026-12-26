import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

class _GameItem {
  final String id;
  final String title;
  final String category;
  final String platform;
  final String sizeLabel;
  final double rating;
  final String description;
  final int accentColorValue;
  final IconData icon;
  final bool isFeatured;

  const _GameItem({
    required this.id,
    required this.title,
    required this.category,
    required this.platform,
    required this.sizeLabel,
    required this.rating,
    required this.description,
    required this.accentColorValue,
    required this.icon,
    this.isFeatured = false,
  });
}

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  static const List<String> _categories = [
    'Tout',
    'Action',
    'RPG',
    'Rétro',
    'Aventure',
  ];

  static const List<_GameItem> _games = [
    _GameItem(
      id: 'game_cyberpunk',
      title: 'Cyberpunk 2077',
      category: 'RPG',
      platform: 'Cloud • Manette',
      sizeLabel: 'Streaming 4K',
      rating: 9.2,
      description:
          'Plongez dans la mégalopole futuriste de Night City en tant que mercenaire cybernétique dans un monde ouvert spectaculaire.',
      accentColorValue: 0xFFEAB308,
      icon: Icons.memory_rounded,
      isFeatured: true,
    ),
    _GameItem(
      id: 'game_horizon',
      title: 'Horizon Forbidden West',
      category: 'Aventure',
      platform: 'Cloud • Manette',
      sizeLabel: 'Streaming 4K',
      rating: 9.0,
      description:
          'Rejoignez Aloy dans son périple vers l\'Ouest Prohibé pour percer les mystères des machines colossales.',
      accentColorValue: 0xFF0EA5E9,
      icon: Icons.explore_rounded,
    ),
    _GameItem(
      id: 'game_daysgone',
      title: 'Days Gone',
      category: 'Action',
      platform: 'Cloud • Manette',
      sizeLabel: 'Streaming HD',
      rating: 8.5,
      description:
          'Parcourez les routes dévastées de l\'Oregon à moto et survivez face aux hordes dans un monde post-apocalyptique tendu.',
      accentColorValue: 0xFFE50914,
      icon: Icons.two_wheeler_rounded,
    ),
    _GameItem(
      id: 'game_retro',
      title: 'Super Retro Classics',
      category: 'Rétro',
      platform: 'Mobile • Clavier',
      sizeLabel: '185 Mo',
      rating: 9.4,
      description:
          'Une compilation officielle des plus grands classiques arcade 8-bit et 16-bit jouables instantanément hors ligne.',
      accentColorValue: 0xFF8B5CF6,
      icon: Icons.sports_esports_rounded,
    ),
    _GameItem(
      id: 'game_deadcells',
      title: 'Dead Cells',
      category: 'Action',
      platform: 'Mobile • Manette',
      sizeLabel: '1,2 Go',
      rating: 9.1,
      description:
          'Un roguelite nerveux et exigeant à travers un château en perpétuelle mutation rempli de secrets et de boss redoutables.',
      accentColorValue: 0xFFEF4444,
      icon: Icons.flash_on_rounded,
    ),
    _GameItem(
      id: 'game_arcade',
      title: 'Pixel Fighters Arcade',
      category: 'Rétro',
      platform: 'Mobile • Manette',
      sizeLabel: '320 Mo',
      rating: 8.7,
      description:
          'Combat rétro dynamique avec mode multijoueur local et classements hebdomadaires WaveFlix.',
      accentColorValue: 0xFF10B981,
      icon: Icons.videogame_asset_rounded,
    ),
    _GameItem(
      id: 'game_oxenfree',
      title: 'Oxenfree II : Lost Signals',
      category: 'Aventure',
      platform: 'Mobile • Cloud',
      sizeLabel: '2,4 Go',
      rating: 8.6,
      description:
          'Un thriller surnaturel captivant où chaque dialogue façonne le mystère des signaux radio étranges.',
      accentColorValue: 0xFF6366F1,
      icon: Icons.radio_rounded,
    ),
  ];

  String _selectedCategory = 'Tout';

  List<_GameItem> get _filteredGames {
    if (_selectedCategory == 'Tout') return _games;
    return _games.where((g) => g.category == _selectedCategory).toList();
  }

  void _showGameSheet(_GameItem game) {
    final accent = Color(game.accentColorValue);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [
                            accent,
                            accent.withValues(alpha: 0.45),
                          ],
                        ),
                      ),
                      child: Icon(game.icon, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            game.title,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${game.category} • ${game.platform}',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _InfoPill(
                      icon: Icons.star_rounded,
                      label: game.rating.toStringAsFixed(1),
                      color: AppTheme.gold,
                    ),
                    const SizedBox(width: 8),
                    _InfoPill(
                      icon: Icons.cloud_download_rounded,
                      label: game.sizeLabel,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    const _InfoPill(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Sans pub',
                      color: AppTheme.success,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  game.description,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Lancement de « ${game.title} » (${game.platform})...',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Jouer'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryRed,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Téléchargement de « ${game.title} » (${game.sizeLabel}) ajouté à la file.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Installer'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.divider),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final featured = _games.firstWhere((g) => g.isFeatured, orElse: () => _games.first);
    final games = _filteredGames;
    final pad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Jeux & Rétrogaming'),
      ),
      body: CustomScrollView(
        slivers: [
          // Featured Game Banner
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.fromLTRB(pad, 8, pad, 18),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(featured.accentColorValue).withValues(alpha: 0.42),
                    AppTheme.accentPurple.withValues(alpha: 0.25),
                    AppTheme.surface,
                  ],
                ),
                border: Border.all(
                  color: Color(featured.accentColorValue).withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'À LA UNE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Inclus avec votre abonnement',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    featured.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    featured.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () => _showGameSheet(featured),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Jouer maintenant'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => _showGameSheet(featured),
                        icon: const Icon(Icons.info_outline_rounded),
                        label: const Text('Détails'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white30),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Category filter
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 14),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final selected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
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
            ),
          ),
          // Games list
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 28),
            sliver: SliverList.separated(
              itemCount: games.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final game = games[index];
                final accent = Color(game.accentColorValue);

                return Material(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showGameSheet(game),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.divider),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  accent,
                                  accent.withValues(alpha: 0.4),
                                ],
                              ),
                            ),
                            child: Icon(
                              game.icon,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  game.title,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${game.category} • ${game.platform}',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: AppTheme.gold,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      game.rating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        color: AppTheme.gold,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      game.sizeLabel,
                                      style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _showGameSheet(game),
                            icon: const Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppTheme.primaryRed,
                              size: 32,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

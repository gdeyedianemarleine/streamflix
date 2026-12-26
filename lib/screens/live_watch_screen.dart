import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/live_channel.dart';

class _RadioStation {
  final String id;
  final String name;
  final String genre;
  final String currentTrack;
  final String frequency;
  final int listeners;
  final Color accentColor;
  final IconData icon;

  const _RadioStation({
    required this.id,
    required this.name,
    required this.genre,
    required this.currentTrack,
    required this.frequency,
    required this.listeners,
    required this.accentColor,
    required this.icon,
  });
}

class _EpgSlot {
  final String timeRange;
  final String title;
  final String subtitle;
  final bool isNow;

  const _EpgSlot({
    required this.timeRange,
    required this.title,
    required this.subtitle,
    this.isNow = false,
  });
}

class LiveWatchScreen extends StatefulWidget {
  const LiveWatchScreen({super.key});

  @override
  State<LiveWatchScreen> createState() => _LiveWatchScreenState();
}

class _LiveWatchScreenState extends State<LiveWatchScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _equalizerController;
  late final AnimationController _pulseController;

  LiveChannel _selectedChannel = LiveChannels.all.first;
  String? _playingStationId;

  static const List<_RadioStation> _stations = [
    _RadioStation(
      id: 'ww-hits',
      name: 'WaveFlix Hits',
      genre: 'Pop • Électro • Top 40',
      currentTrack: 'DJ Nova — Nuits de Néon (Mix Direct)',
      frequency: '98.4 FM',
      listeners: 6420,
      accentColor: AppTheme.primaryRed,
      icon: Icons.graphic_eq_rounded,
    ),
    _RadioStation(
      id: 'cine-soundtracks',
      name: 'Ciné Soundtracks',
      genre: 'Bandes Originales • Orchestral',
      currentTrack: 'Hans Zimmer — Time (Live Prague)',
      frequency: '101.2 FM',
      listeners: 4180,
      accentColor: AppTheme.accentPurple,
      icon: Icons.movie_filter_rounded,
    ),
    _RadioStation(
      id: 'lofi-chill',
      name: 'Lo-Fi Chill',
      genre: 'Chillhop • Étude • Détente',
      currentTrack: 'Midnight Rain — Tokyo Café 24/7',
      frequency: '93.7 FM',
      listeners: 8950,
      accentColor: Color(0xFF06B6D4),
      icon: Icons.nights_stay_rounded,
    ),
    _RadioStation(
      id: 'anime-ost',
      name: 'Anime OST FM',
      genre: 'J-Pop • Openings • Génériques',
      currentTrack: 'Shibuya Pulse — Opening Collection',
      frequency: '105.9 FM',
      listeners: 7310,
      accentColor: Color(0xFFF97316),
      icon: Icons.auto_awesome_rounded,
    ),
    _RadioStation(
      id: 'rock-classics',
      name: 'Rock Classics',
      genre: 'Rock 80s–2000s • Légendes',
      currentTrack: 'Electric Horizon — Midnight Highway',
      frequency: '96.1 FM',
      listeners: 3890,
      accentColor: AppTheme.gold,
      icon: Icons.music_note_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _equalizerController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _toggleStation(_RadioStation station) {
    setState(() {
      if (_playingStationId == station.id) {
        _playingStationId = null;
        _equalizerController.stop();
      } else {
        _playingStationId = station.id;
        _equalizerController.repeat();
      }
    });
  }

  Future<void> _openStreamUrl(LiveChannel channel) async {
    final uri = Uri.parse(channel.streamUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d’ouvrir le flux ${channel.name}.'),
        ),
      );
    }
  }

  List<_EpgSlot> _epgForChannel(LiveChannel channel) {
    final upNextMap = <String, List<_EpgSlot>>{
      'ww-cine-hd': const [
        _EpgSlot(
          timeRange: '22:45 – 00:50',
          title: 'Horizon Perdu (4K HDR)',
          subtitle: 'Science-fiction • 2025 • VF / VOSTFR',
        ),
        _EpgSlot(
          timeRange: '00:50 – 02:35',
          title: 'La Dernière Sentinelle',
          subtitle: 'Action • Thriller • HD',
        ),
      ],
      'ww-series-247': const [
        _EpgSlot(
          timeRange: '21:50 – 22:45',
          title: 'L’Ombre du Réseau — Épisode 5',
          subtitle: 'Thriller • Saison 2 • VF',
        ),
        _EpgSlot(
          timeRange: '22:45 – 23:40',
          title: 'L’Ombre du Réseau — Épisode 6',
          subtitle: 'Thriller • Final de saison',
        ),
      ],
      'ww-anime-nonstop': const [
        _EpgSlot(
          timeRange: '21:30 – 22:00',
          title: 'Lames de Minuit — Épisode 12',
          subtitle: 'Shōnen • VOSTFR HD',
        ),
        _EpgSlot(
          timeRange: '22:00 – 22:30',
          title: 'Chroniques d’Aether — Épisode 1',
          subtitle: 'Fantasy • Nouvelle saison',
        ),
      ],
      'ww-sport-live': const [
        _EpgSlot(
          timeRange: '21:00 – 23:00',
          title: 'Soirée Champions — Le Direct',
          subtitle: 'Football • Commentaires FR',
        ),
        _EpgSlot(
          timeRange: '23:00 – 00:00',
          title: 'Débrief & Meilleurs Buts',
          subtitle: 'Magazine sportif',
        ),
      ],
      'ww-decouverte': const [
        _EpgSlot(
          timeRange: '22:00 – 23:00',
          title: 'Cités Oubliées du Désert',
          subtitle: 'Histoire • Documentaire 4K',
        ),
        _EpgSlot(
          timeRange: '23:00 – 00:00',
          title: 'Au Cœur des Volcans',
          subtitle: 'Nature • Science',
        ),
      ],
      'ww-kids-tv': const [
        _EpgSlot(
          timeRange: '19:30 – 20:00',
          title: 'Le Labo des Petits Génies',
          subtitle: 'Animation • 7+ • VF',
        ),
        _EpgSlot(
          timeRange: '20:00 – 20:30',
          title: 'Contes de la Forêt Magique',
          subtitle: 'Aventure • Tous publics',
        ),
      ],
    };

    return [
      _EpgSlot(
        timeRange: 'En cours',
        title: channel.currentShow,
        subtitle: '${channel.category} • Direct HD • ${channel.formattedViewers} spectateurs',
        isNow: true,
      ),
      ...(upNextMap[channel.id] ??
          const [
            _EpgSlot(
              timeRange: 'À suivre',
              title: 'Sélection WaveFlix en Direct',
              subtitle: 'Programmation continue 24h/24',
            ),
          ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          children: [
            const Text('WaveFlix Live'),
            const SizedBox(width: 10),
            FadeTransition(
              opacity: Tween<double>(begin: 0.45, end: 1.0)
                  .animate(_pulseController),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 7, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'DIRECT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryRed,
          indicatorWeight: 3,
          labelColor: AppTheme.textPrimary,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          tabs: const [
            Tab(icon: Icon(Icons.live_tv_rounded, size: 20), text: 'Chaînes TV'),
            Tab(icon: Icon(Icons.radio_rounded, size: 20), text: 'Radio FM'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTvChannelsTab(horizontalPad),
          _buildRadioTab(horizontalPad),
        ],
      ),
    );
  }

  Widget _buildTvChannelsTab(double horizontalPad) {
    final epgSlots = _epgForChannel(_selectedChannel);
    final isWide = Responsive.isTablet(context) || Responsive.isDesktop(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, 32),
      children: [
        _buildLivePreviewBanner(_selectedChannel),
        const SizedBox(height: 22),
        const Text(
          'Guide TV (EPG)',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...epgSlots.map(_buildEpgTile),
        const SizedBox(height: 22),
        const Text(
          'Toutes les chaînes',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: LiveChannels.all.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 3 : 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: isWide ? 1.85 : 1.38,
          ),
          itemBuilder: (context, index) {
            final channel = LiveChannels.all[index];
            final isSelected = channel.id == _selectedChannel.id;
            return _buildChannelCard(channel, isSelected);
          },
        ),
      ],
    );
  }

  Widget _buildLivePreviewBanner(LiveChannel channel) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            channel.accentColor.withValues(alpha: 0.42),
            AppTheme.surface,
            AppTheme.background,
          ],
        ),
        border: Border.all(
          color: channel.accentColor.withValues(alpha: 0.45),
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 7, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'EN DIRECT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.visibility_rounded,
                      size: 13,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${channel.formattedViewers} spectateurs',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: channel.accentColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  channel.category,
                  style: TextStyle(
                    color: channel.accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            channel.name,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            channel.currentShow,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openStreamUrl(channel),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text(
                    'Regarder en direct',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: () => _openStreamUrl(channel),
                tooltip: 'Ouvrir dans le navigateur',
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.textPrimary,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEpgTile(_EpgSlot slot) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: slot.isNow ? AppTheme.surfaceElevated : AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: slot.isNow
              ? AppTheme.primaryRed.withValues(alpha: 0.6)
              : AppTheme.divider,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: slot.isNow
                  ? AppTheme.primaryRed.withValues(alpha: 0.2)
                  : AppTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              slot.isNow ? 'En ce moment' : 'À suivre',
              style: TextStyle(
                color: slot.isNow ? AppTheme.primaryRed : AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${slot.timeRange} • ${slot.subtitle}',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelCard(LiveChannel channel, bool isSelected) {
    return InkWell(
      onTap: () => setState(() => _selectedChannel = channel),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.surfaceElevated : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? channel.accentColor : AppTheme.divider,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: channel.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    channel.category,
                    style: TextStyle(
                      color: channel.accentColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isSelected)
                  const Icon(
                    Icons.equalizer_rounded,
                    size: 16,
                    color: AppTheme.textPrimary,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              channel.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${channel.formattedViewers} en direct',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioTab(double horizontalPad) {
    final activeStation = _playingStationId == null
        ? null
        : _stations.firstWhere((s) => s.id == _playingStationId);

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, 32),
      children: [
        if (activeStation != null) ...[
          _buildNowPlayingRadioCard(activeStation),
          const SizedBox(height: 20),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.divider),
            ),
            child: const Row(
              children: [
                Icon(Icons.headphones_rounded, color: AppTheme.accentPurple, size: 28),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Stations Radio FM WaveFlix',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Sélectionnez une station pour écouter la musique en direct.',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        const Text(
          'Stations disponibles',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        ..._stations.map((station) {
          final isPlaying = _playingStationId == station.id;
          return _buildStationTile(station, isPlaying);
        }),
      ],
    );
  }

  Widget _buildNowPlayingRadioCard(_RadioStation station) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            station.accentColor.withValues(alpha: 0.35),
            AppTheme.surface,
          ],
        ),
        border: Border.all(color: station.accentColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: station.accentColor.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: _AnimatedSoundBars(
                animation: _equalizerController,
                color: station.accentColor,
                barCount: 4,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EN ÉCOUTE • ${station.frequency}',
                  style: TextStyle(
                    color: station.accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  station.name,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  station.currentTrack,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            onPressed: () => _toggleStation(station),
            style: IconButton.styleFrom(
              backgroundColor: station.accentColor,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.pause_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildStationTile(_RadioStation station, bool isPlaying) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isPlaying ? AppTheme.surfaceElevated : AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPlaying
              ? station.accentColor.withValues(alpha: 0.7)
              : AppTheme.divider,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        onTap: () => _toggleStation(station),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: station.accentColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: isPlaying
              ? Center(
                  child: _AnimatedSoundBars(
                    animation: _equalizerController,
                    color: station.accentColor,
                    barCount: 3,
                  ),
                )
              : Icon(station.icon, color: station.accentColor),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                station.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              station.frequency,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                station.currentTrack,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${station.genre} • ${(station.listeners / 1000).toStringAsFixed(1).replaceAll('.', ',')}k auditeurs',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        trailing: IconButton(
          onPressed: () => _toggleStation(station),
          style: IconButton.styleFrom(
            backgroundColor: isPlaying
                ? station.accentColor
                : AppTheme.surfaceElevated,
            foregroundColor: Colors.white,
          ),
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
        ),
      ),
    );
  }
}

class _AnimatedSoundBars extends StatelessWidget {
  final Animation<double> animation;
  final Color color;
  final int barCount;

  const _AnimatedSoundBars({
    required this.animation,
    required this.color,
    this.barCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(barCount, (index) {
            final phase = (animation.value * 2 * math.pi) + (index * 1.15);
            final height = 7.0 + ((math.sin(phase) + 1) / 2) * 16.0;
            return Container(
              width: 3.5,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }
}

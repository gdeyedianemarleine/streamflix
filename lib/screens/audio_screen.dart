import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/audio_track.dart';
import '../providers/audio_state.dart';

class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key});

  static Future<void> showNowPlayingSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NowPlayingSheet(),
    );
  }

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen> {
  String _selectedCategory = AudioCatalog.categoryAll;

  List<AudioTrack> get _filteredTracks =>
      AudioCatalog.byCategory(_selectedCategory);

  void _openNowPlaying() {
    AudioScreen.showNowPlayingSheet(context);
  }

  void _playAndMaybeOpen(
    AudioState audio,
    AudioTrack track, {
    required List<AudioTrack> queue,
    bool openPlayer = false,
  }) {
    if (openPlayer) {
      if (audio.currentTrack?.id != track.id) {
        audio.playTrack(track, fromQueue: queue);
      }
      _openNowPlaying();
      return;
    }
    audio.playTrack(track, fromQueue: queue);
  }

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioState>();
    final tracks = _filteredTracks;
    final pad = Responsive.horizontalPadding(context);
    final isMobile = Responsive.isMobile(context);

    final AudioTrack heroTrack =
        audio.currentTrack ?? (tracks.isNotEmpty ? tracks.first : AudioCatalog.all.first);
    final bool isHeroActive = audio.currentTrack?.id == heroTrack.id;
    final bool isHeroPlaying = isHeroActive && audio.isPlaying;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Audio & Podcasts'),
        actions: [
          if (audio.currentTrack != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: _openNowPlaying,
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.textPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: _AnimatedEqualizer(
                  isPlaying: audio.isPlaying,
                  color: audio.currentTrack!.accentColor,
                  height: 14,
                  barCount: 3,
                ),
                label: const Text(
                  'Lecteur',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Featured Audio Hero Card
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, 8, pad, 18),
                  child: _FeaturedAudioHero(
                    track: heroTrack,
                    isCurrentTrack: isHeroActive,
                    isPlaying: isHeroPlaying,
                    isBuffering: isHeroActive && audio.isBuffering,
                    onPlayPause: () {
                      if (isHeroActive) {
                        audio.togglePlayPause();
                      } else {
                        _playAndMaybeOpen(
                          audio,
                          heroTrack,
                          queue: tracks.isNotEmpty ? tracks : AudioCatalog.all,
                        );
                      }
                    },
                    onExpand: () {
                      if (!isHeroActive) {
                        _playAndMaybeOpen(
                          audio,
                          heroTrack,
                          queue: tracks.isNotEmpty ? tracks : AudioCatalog.all,
                          openPlayer: true,
                        );
                      } else {
                        _openNowPlaying();
                      }
                    },
                  ),
                ),
              ),

              // Category Filter Chips
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: AudioCatalog.categories.map((category) {
                        final selected = _selectedCategory == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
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
                ),
              ),

              // Section Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, 12),
                  child: Row(
                    children: [
                      Text(
                        _selectedCategory == AudioCatalog.categoryAll
                            ? 'Sélection Audio'
                            : _selectedCategory,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${tracks.length} pistes',
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Responsive List (mobile) or Grid (tablet/desktop)
              if (isMobile)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    0,
                    pad,
                    audio.currentTrack != null ? 104 : 28,
                  ),
                  sliver: SliverList.separated(
                    itemCount: tracks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final track = tracks[index];
                      final isCurrent = audio.currentTrack?.id == track.id;
                      return _AudioListTile(
                        track: track,
                        isCurrent: isCurrent,
                        isPlaying: isCurrent && audio.isPlaying,
                        isBuffering: isCurrent && audio.isBuffering,
                        onTap: () => _playAndMaybeOpen(
                          audio,
                          track,
                          queue: tracks,
                        ),
                        onExpand: () => _playAndMaybeOpen(
                          audio,
                          track,
                          queue: tracks,
                          openPlayer: true,
                        ),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    0,
                    pad,
                    audio.currentTrack != null ? 108 : 32,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: Responsive.isDesktop(context) ? 3 : 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: Responsive.isDesktop(context) ? 2.15 : 2.0,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final track = tracks[index];
                        final isCurrent = audio.currentTrack?.id == track.id;
                        return _AudioGridCard(
                          track: track,
                          isCurrent: isCurrent,
                          isPlaying: isCurrent && audio.isPlaying,
                          isBuffering: isCurrent && audio.isBuffering,
                          onTap: () => _playAndMaybeOpen(
                            audio,
                            track,
                            queue: tracks,
                          ),
                          onExpand: () => _playAndMaybeOpen(
                            audio,
                            track,
                            queue: tracks,
                            openPlayer: true,
                          ),
                        );
                      },
                      childCount: tracks.length,
                    ),
                  ),
                ),
            ],
          ),

          // Active Audio Mini Player Bar
          if (audio.currentTrack != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: _ActiveAudioPlayerBar(
                  track: audio.currentTrack!,
                  isPlaying: audio.isPlaying,
                  isBuffering: audio.isBuffering,
                  progress: audio.progress,
                  onTap: _openNowPlaying,
                  onPlayPause: audio.togglePlayPause,
                  onNext: audio.next,
                  onClose: audio.stop,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeaturedAudioHero extends StatelessWidget {
  final AudioTrack track;
  final bool isCurrentTrack;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onPlayPause;
  final VoidCallback onExpand;

  const _FeaturedAudioHero({
    required this.track,
    required this.isCurrentTrack,
    required this.isPlaying,
    required this.isBuffering,
    required this.onPlayPause,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    final accent = track.accentColor;
    final isWide = !Responsive.isMobile(context);

    return Container(
      padding: EdgeInsets.all(isWide ? 24 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.42),
            AppTheme.accentPurple.withValues(alpha: 0.22),
            AppTheme.surface,
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isCurrentTrack
                      ? AppTheme.primaryRed
                      : Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isPlaying) ...[
                      const _AnimatedEqualizer(
                        isPlaying: true,
                        color: Colors.white,
                        height: 11,
                        barCount: 3,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      isCurrentTrack
                          ? (isPlaying ? 'EN LECTURE' : 'EN PAUSE')
                          : (track.isLive ? 'RADIO EN DIRECT' : 'À LA UNE'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${track.category} • ${track.durationLabel}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _TrackArtwork(
                track: track,
                size: isWide ? 106 : 82,
                borderRadius: 16,
                showEqualizerOverlay: isPlaying,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isWide ? 24 : 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      track.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onPlayPause,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                icon: isBuffering
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.black,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                label: Text(
                  isPlaying
                      ? 'Pause'
                      : (isCurrentTrack ? 'Reprendre' : 'Écouter'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onExpand,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white30),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.open_in_full_rounded, size: 18),
                label: const Text('Plein écran'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AudioListTile extends StatelessWidget {
  final AudioTrack track;
  final bool isCurrent;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onTap;
  final VoidCallback onExpand;

  const _AudioListTile({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.isBuffering,
    required this.onTap,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    final accent = track.accentColor;

    return Material(
      color: isCurrent
          ? accent.withValues(alpha: 0.14)
          : AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCurrent
                  ? accent.withValues(alpha: 0.65)
                  : AppTheme.divider,
            ),
          ),
          child: Row(
            children: [
              _TrackArtwork(
                track: track,
                size: 58,
                borderRadius: 12,
                showEqualizerOverlay: isPlaying,
                showBufferingOverlay: isBuffering,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent ? Colors.white : AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            track.category,
                            style: TextStyle(
                              color: accent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          track.durationLabel,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onTap,
                tooltip: isPlaying ? 'Mettre en pause' : 'Écouter',
                icon: isBuffering
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: accent,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                        color: isCurrent ? accent : AppTheme.primaryRed,
                        size: 32,
                      ),
              ),
              IconButton(
                onPressed: onExpand,
                tooltip: 'Ouvrir le lecteur plein écran',
                icon: const Icon(
                  Icons.open_in_full_rounded,
                  color: AppTheme.textSecondary,
                  size: 19,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AudioGridCard extends StatelessWidget {
  final AudioTrack track;
  final bool isCurrent;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onTap;
  final VoidCallback onExpand;

  const _AudioGridCard({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.isBuffering,
    required this.onTap,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    final accent = track.accentColor;

    return Material(
      color: isCurrent ? accent.withValues(alpha: 0.16) : AppTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isCurrent
                  ? accent.withValues(alpha: 0.7)
                  : AppTheme.divider,
            ),
          ),
          child: Row(
            children: [
              _TrackArtwork(
                track: track,
                size: 76,
                borderRadius: 14,
                showEqualizerOverlay: isPlaying,
                showBufferingOverlay: isBuffering,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${track.category} • ${track.durationLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.artist,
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
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: onTap,
                    tooltip: isPlaying ? 'Mettre en pause' : 'Écouter',
                    icon: isBuffering
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: accent,
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                            color: isCurrent ? accent : AppTheme.primaryRed,
                            size: 32,
                          ),
                  ),
                  IconButton(
                    onPressed: onExpand,
                    tooltip: 'Ouvrir le lecteur',
                    icon: const Icon(
                      Icons.open_in_full_rounded,
                      color: AppTheme.textMuted,
                      size: 18,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveAudioPlayerBar extends StatelessWidget {
  final AudioTrack track;
  final bool isPlaying;
  final bool isBuffering;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onClose;

  const _ActiveAudioPlayerBar({
    required this.track,
    required this.isPlaying,
    required this.isBuffering,
    required this.progress,
    required this.onTap,
    required this.onPlayPause,
    required this.onNext,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final accent = track.accentColor;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: isBuffering ? null : progress.clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: AppTheme.divider,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                  child: Row(
                    children: [
                      _TrackArtwork(
                        track: track,
                        size: 44,
                        borderRadius: 10,
                        showEqualizerOverlay: isPlaying,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.artist,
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
                      IconButton(
                        onPressed: onPlayPause,
                        tooltip: isPlaying ? 'Mettre en pause' : 'Lire',
                        icon: isBuffering
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: accent,
                                ),
                              )
                            : Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: onNext,
                        tooltip: 'Piste suivante',
                        icon: const Icon(
                          Icons.skip_next_rounded,
                          color: AppTheme.textPrimary,
                          size: 24,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: onClose,
                        tooltip: 'Arrêter',
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppTheme.textMuted,
                          size: 20,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NowPlayingSheet extends StatefulWidget {
  const _NowPlayingSheet();

  @override
  State<_NowPlayingSheet> createState() => _NowPlayingSheetState();
}

class _NowPlayingSheetState extends State<_NowPlayingSheet> {
  static const List<double> _speedOptions = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
  static const List<int?> _sleepOptions = [null, 15, 30, 60];

  double? _dragValue;

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 86400);
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _showSpeedPicker(BuildContext context, AudioState audio) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vitesse de lecture',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _speedOptions.map((spd) {
                    final selected = (audio.speed - spd).abs() < 0.01;
                    return ChoiceChip(
                      label: Text('${spd}x'),
                      selected: selected,
                      onSelected: (_) {
                        audio.setSpeed(spd);
                        Navigator.of(sheetCtx).pop();
                      },
                      selectedColor: AppTheme.primaryRed,
                      backgroundColor: AppTheme.surfaceElevated,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      side: BorderSide.none,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSleepTimerPicker(BuildContext context, AudioState audio) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Minuteur de mise en veille',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ..._sleepOptions.map((minutes) {
                  final selected = audio.sleepTimerMinutes == minutes;
                  final label = minutes == null
                      ? 'Désactivé'
                      : 'Arrêter après $minutes minutes';
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      minutes == null
                          ? Icons.timer_off_outlined
                          : Icons.bedtime_rounded,
                      color: selected
                          ? AppTheme.primaryRed
                          : AppTheme.textSecondary,
                    ),
                    title: Text(
                      label,
                      style: TextStyle(
                        color: selected
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppTheme.primaryRed,
                          )
                        : null,
                    onTap: () {
                      audio.setSleepTimer(minutes);
                      Navigator.of(sheetCtx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioState>(
      builder: (context, audio, _) {
        final track = audio.currentTrack ??
            (audio.queue.isNotEmpty ? audio.queue.first : AudioCatalog.all.first);
        final accent = track.accentColor;
        final totalMs = audio.duration.inMilliseconds;
        final sliderProgress = _dragValue ?? audio.progress;
        final displayedPosition = _dragValue != null && totalMs > 0
            ? Duration(milliseconds: (_dragValue! * totalMs).round())
            : audio.position;
        final isWide = !Responsive.isMobile(context);

        return Container(
          height: MediaQuery.sizeOf(context).height * 0.94,
          decoration: BoxDecoration(
            color: AppTheme.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accent.withValues(alpha: 0.34),
                AppTheme.surface,
                AppTheme.background,
              ],
              stops: const [0.0, 0.42, 1.0],
            ),
          ),
          child: Column(
            children: [
              // Handle & Top Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'Réduire',
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'EN LECTURE',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                track.category,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _showSleepTimerPicker(context, audio),
                          tooltip: 'Minuteur de veille',
                          icon: Icon(
                            Icons.bedtime_rounded,
                            color: audio.sleepTimerMinutes != null
                                ? AppTheme.gold
                                : Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    isWide ? 48 : 24,
                    8,
                    isWide ? 48 : 24,
                    28,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Large Artwork
                      Center(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.42),
                                blurRadius: 34,
                                offset: const Offset(0, 16),
                              ),
                            ],
                          ),
                          child: _TrackArtwork(
                            track: track,
                            size: isWide ? 260 : 230,
                            borderRadius: 24,
                            showEqualizerOverlay: audio.isPlaying,
                            showBufferingOverlay: audio.isBuffering,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Animated Equalizer + Title + Artist
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _AnimatedEqualizer(
                            isPlaying: audio.isPlaying,
                            color: accent,
                            height: 18,
                            barCount: 5,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              track.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        track.artist,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      if (audio.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryRed.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.primaryRed.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppTheme.primaryRed,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  audio.errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      // Interactive Seek Slider
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: accent,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: Colors.white,
                          overlayColor: accent.withValues(alpha: 0.2),
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                          ),
                        ),
                        child: Slider(
                          value: sliderProgress.clamp(0.0, 1.0),
                          onChanged: totalMs > 0
                              ? (val) => setState(() => _dragValue = val)
                              : null,
                          onChangeEnd: totalMs > 0
                              ? (val) {
                                  final target = Duration(
                                    milliseconds: (val * totalMs).round(),
                                  );
                                  setState(() => _dragValue = null);
                                  audio.seekTo(target);
                                }
                              : null,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDuration(displayedPosition),
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              totalMs > 0
                                  ? _formatDuration(audio.duration)
                                  : track.durationLabel,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Primary Transport Controls
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            onPressed: audio.toggleShuffle,
                            tooltip: 'Lecture aléatoire',
                            icon: Icon(
                              Icons.shuffle_rounded,
                              color: audio.isShuffle
                                  ? accent
                                  : AppTheme.textSecondary,
                              size: 24,
                            ),
                          ),
                          IconButton(
                            onPressed: audio.previous,
                            tooltip: 'Piste précédente',
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                          SizedBox(
                            width: 68,
                            height: 68,
                            child: FilledButton(
                              onPressed: audio.togglePlayPause,
                              style: FilledButton.styleFrom(
                                shape: const CircleBorder(),
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                padding: EdgeInsets.zero,
                              ),
                              child: audio.isBuffering
                                  ? const SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.8,
                                        color: Colors.black,
                                      ),
                                    )
                                  : Icon(
                                      audio.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 38,
                                    ),
                            ),
                          ),
                          IconButton(
                            onPressed: audio.next,
                            tooltip: 'Piste suivante',
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                          IconButton(
                            onPressed: audio.toggleRepeat,
                            tooltip: 'Répéter la piste',
                            icon: Icon(
                              audio.isRepeat
                                  ? Icons.repeat_one_rounded
                                  : Icons.repeat_rounded,
                              color: audio.isRepeat
                                  ? accent
                                  : AppTheme.textSecondary,
                              size: 24,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Secondary Pills: Speed & Sleep Timer
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ActionChip(
                            onPressed: () => _showSpeedPicker(context, audio),
                            avatar: const Icon(
                              Icons.speed_rounded,
                              size: 16,
                              color: AppTheme.textPrimary,
                            ),
                            label: Text('Vitesse ${audio.speed}x'),
                            backgroundColor: AppTheme.surfaceElevated,
                            labelStyle: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            side: const BorderSide(color: AppTheme.divider),
                          ),
                          ActionChip(
                            onPressed: () =>
                                _showSleepTimerPicker(context, audio),
                            avatar: Icon(
                              Icons.bedtime_rounded,
                              size: 16,
                              color: audio.sleepTimerMinutes != null
                                  ? AppTheme.gold
                                  : AppTheme.textPrimary,
                            ),
                            label: Text(
                              audio.sleepTimerMinutes != null
                                  ? 'Veille : ${audio.sleepTimerMinutes} min'
                                  : 'Minuteur veille',
                            ),
                            backgroundColor: AppTheme.surfaceElevated,
                            labelStyle: TextStyle(
                              color: audio.sleepTimerMinutes != null
                                  ? AppTheme.gold
                                  : AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: audio.sleepTimerMinutes != null
                                  ? AppTheme.gold.withValues(alpha: 0.5)
                                  : AppTheme.divider,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 26),

                      // Queue Section
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.queue_music_rounded,
                              color: AppTheme.textPrimary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'File d\'attente',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${audio.queue.length} pistes',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: audio.queue.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final qTrack = audio.queue[index];
                          final isCurrent = audio.currentTrack?.id == qTrack.id;
                          return Material(
                            color: isCurrent
                                ? qTrack.accentColor.withValues(alpha: 0.16)
                                : AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => audio.playTrack(
                                qTrack,
                                fromQueue: audio.queue,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    _TrackArtwork(
                                      track: qTrack,
                                      size: 44,
                                      borderRadius: 10,
                                      showEqualizerOverlay:
                                          isCurrent && audio.isPlaying,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            qTrack.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: isCurrent
                                                  ? Colors.white
                                                  : AppTheme.textPrimary,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${qTrack.artist} • ${qTrack.durationLabel}',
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
                                    if (isCurrent)
                                      _AnimatedEqualizer(
                                        isPlaying: audio.isPlaying,
                                        color: qTrack.accentColor,
                                        height: 16,
                                        barCount: 3,
                                      )
                                    else
                                      const Icon(
                                        Icons.play_arrow_rounded,
                                        color: AppTheme.textMuted,
                                        size: 22,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrackArtwork extends StatelessWidget {
  final AudioTrack track;
  final double size;
  final double borderRadius;
  final bool showEqualizerOverlay;
  final bool showBufferingOverlay;

  const _TrackArtwork({
    required this.track,
    required this.size,
    required this.borderRadius,
    this.showEqualizerOverlay = false,
    this.showBufferingOverlay = false,
  });

  IconData _categoryIcon() {
    switch (track.category) {
      case AudioCatalog.categoryPodcast:
        return Icons.podcasts_rounded;
      case AudioCatalog.categorySoundtrack:
        return Icons.movie_filter_rounded;
      case AudioCatalog.categoryLiveRadio:
        return Icons.radio_rounded;
      default:
        return Icons.music_note_rounded;
    }
  }

  Widget _fallbackBox() {
    final accent = track.accentColor;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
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
        _categoryIcon(),
        color: Colors.white,
        size: size * 0.42,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: track.artworkUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => _fallbackBox(),
              errorWidget: (_, __, ___) => _fallbackBox(),
            ),
            if (showBufferingOverlay)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                alignment: Alignment.center,
                child: SizedBox(
                  width: size * 0.34,
                  height: size * 0.34,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                ),
              )
            else if (showEqualizerOverlay)
              Container(
                color: Colors.black.withValues(alpha: 0.42),
                alignment: Alignment.center,
                child: _AnimatedEqualizer(
                  isPlaying: true,
                  color: Colors.white,
                  height: (size * 0.32).clamp(14.0, 32.0),
                  barCount: 4,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedEqualizer extends StatefulWidget {
  final bool isPlaying;
  final Color color;
  final double height;
  final int barCount;

  const _AnimatedEqualizer({
    required this.isPlaying,
    required this.color,
    this.height = 18,
    this.barCount = 4,
  });

  @override
  State<_AnimatedEqualizer> createState() => _AnimatedEqualizerState();
}

class _AnimatedEqualizerState extends State<_AnimatedEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(widget.barCount, (index) {
              final phase = (_controller.value * 2 * math.pi) + (index * 1.15);
              final factor = widget.isPlaying
                  ? 0.25 + 0.75 * ((math.sin(phase) + 1) / 2)
                  : 0.28 + (index.isEven ? 0.12 : 0.0);
              return Container(
                width: 3,
                height: (widget.height * factor).clamp(3.0, widget.height),
                margin: EdgeInsets.only(
                  right: index == widget.barCount - 1 ? 0 : 2.5,
                ),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

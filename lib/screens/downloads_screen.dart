import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/download_item.dart';
import '../providers/downloads_state.dart';

class DownloadsScreen extends StatelessWidget {
  final VoidCallback? onDiscoverTap;
  final ValueChanged<DownloadItem>? onItemTap;

  const DownloadsScreen({
    super.key,
    this.onDiscoverTap,
    this.onItemTap,
  });

  String _formatStorage(int mb) {
    if (mb >= 1024) {
      return '${(mb / 1024).toStringAsFixed(1).replaceAll('.', ',')} Go';
    }
    return '$mb Mo';
  }

  Future<void> _confirmClearAll(BuildContext context, DownloadsState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: const Text('Tout supprimer ?'),
        content: const Text(
          'Tous les titres téléchargés seront retirés de cet appareil.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      state.clearAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DownloadsState>();
    final hPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Text('Téléchargements'),
        actions: [
          if (state.items.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClearAll(context, state),
              child: const Text(
                'Tout effacer',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 32),
        children: [
          // Smart Downloads banner
          _SmartDownloadsBanner(
            smartDownloads: state.smartDownloads,
            wifiOnly: state.wifiOnly,
            onToggleSmart: state.setSmartDownloads,
            onToggleWifi: state.setWifiOnly,
          ),
          const SizedBox(height: 16),

          // Storage usage bar
          _StorageCard(
            usedLabel: _formatStorage(state.usedStorageMb),
            totalLabel: _formatStorage(state.totalStorageMb),
            ratio: state.storageRatio,
          ),
          const SizedBox(height: 22),

          if (state.items.isEmpty)
            _EmptyDownloadsState(onDiscoverTap: onDiscoverTap)
          else ...[
            Row(
              children: [
                Text(
                  'Vos titres (${state.items.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...state.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DownloadTile(
                  item: item,
                  onTap: () => onItemTap?.call(item),
                  onPause: () => state.pauseDownload(item.mediaId),
                  onResume: () => state.resumeDownload(item.mediaId),
                  onDelete: () => state.removeDownload(item.mediaId),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SmartDownloadsBanner extends StatelessWidget {
  final bool smartDownloads;
  final bool wifiOnly;
  final ValueChanged<bool> onToggleSmart;
  final ValueChanged<bool> onToggleWifi;

  const _SmartDownloadsBanner({
    required this.smartDownloads,
    required this.wifiOnly,
    required this.onToggleSmart,
    required this.onToggleWifi,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.primaryRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Téléchargements intelligents',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Télécharge automatiquement l\'épisode suivant.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: smartDownloads,
                thumbColor: WidgetStateProperty.all(Colors.white),
                activeTrackColor: AppTheme.primaryRed,
                onChanged: onToggleSmart,
              ),
            ],
          ),
          const Divider(height: 20, color: AppTheme.divider),
          Row(
            children: [
              const Icon(
                Icons.wifi_rounded,
                color: AppTheme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Wi-Fi uniquement',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Switch(
                value: wifiOnly,
                thumbColor: WidgetStateProperty.all(Colors.white),
                activeTrackColor: AppTheme.primaryRed,
                onChanged: onToggleWifi,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  final String usedLabel;
  final String totalLabel;
  final double ratio;

  const _StorageCard({
    required this.usedLabel,
    required this.totalLabel,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.storage_rounded,
                color: AppTheme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Stockage hors ligne',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$usedLabel / $totalLabel',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppTheme.surfaceElevated,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadTile extends StatelessWidget {
  final DownloadItem item;
  final VoidCallback onTap;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onDelete;

  const _DownloadTile({
    required this.item,
    required this.onTap,
    required this.onPause,
    required this.onResume,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (item.progress * 100).round();
    final isCompleted = item.status == DownloadStatus.completed;
    final isDownloading = item.status == DownloadStatus.downloading;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SizedBox(
                  width: 96,
                  height: 62,
                  child: item.posterUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: item.posterUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: AppTheme.surfaceElevated),
                          errorWidget: (_, __, ___) => _ThumbFallback(
                            title: item.title,
                          ),
                        )
                      : _ThumbFallback(title: item.title),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.isEpisode
                          ? '${item.episodeLabel} • ${item.quality}'
                          : '${item.typeLabel} • ${item.quality} • ${item.sizeMb} Mo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (isCompleted)
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppTheme.success,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Prêt hors ligne • ${item.sizeMb} Mo',
                            style: const TextStyle(
                              color: AppTheme.success,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: item.progress,
                          minHeight: 4,
                          backgroundColor: AppTheme.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isDownloading
                                ? AppTheme.primaryRed
                                : AppTheme.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.status.labelFr} $percent %',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (!isCompleted)
                IconButton(
                  tooltip: isDownloading ? 'Mettre en pause' : 'Reprendre',
                  onPressed: isDownloading ? onPause : onResume,
                  icon: Icon(
                    isDownloading
                        ? Icons.pause_circle_outline_rounded
                        : Icons.play_circle_outline_rounded,
                    color: AppTheme.textPrimary,
                  ),
                ),
              IconButton(
                tooltip: 'Supprimer',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  final String title;

  const _ThumbFallback({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.movie_rounded,
        color: AppTheme.primaryRed,
        size: 26,
      ),
    );
  }
}

class _EmptyDownloadsState extends StatelessWidget {
  final VoidCallback? onDiscoverTap;

  const _EmptyDownloadsState({this.onDiscoverTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface,
            ),
            child: const Icon(
              Icons.download_for_offline_outlined,
              color: AppTheme.textMuted,
              size: 42,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Aucun téléchargement',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Les films, séries et animes que vous téléchargez apparaîtront ici pour être regardés sans connexion.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          if (onDiscoverTap != null) ...[
            const SizedBox(height: 22),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onDiscoverTap,
              icon: const Icon(Icons.explore_rounded, size: 20),
              label: const Text(
                'Découvrir des titres',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

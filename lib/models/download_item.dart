enum DownloadStatus {
  queued,
  downloading,
  paused,
  completed;

  String get labelFr {
    switch (this) {
      case DownloadStatus.queued:
        return 'En attente';
      case DownloadStatus.downloading:
        return 'Téléchargement…';
      case DownloadStatus.paused:
        return 'En pause';
      case DownloadStatus.completed:
        return 'Téléchargé';
    }
  }
}

class DownloadItem {
  final String mediaId;
  final String title;
  final String typeLabel;
  final String posterUrl;
  final String quality;
  final int sizeMb;
  final double progress; // 0.0 -> 1.0
  final DownloadStatus status;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final String? localFilePath;
  final String? streamUrl;
  final int receivedBytes;
  final int totalBytes;

  const DownloadItem({
    required this.mediaId,
    required this.title,
    required this.typeLabel,
    required this.posterUrl,
    this.quality = 'HD 1080p',
    required this.sizeMb,
    this.progress = 0.0,
    this.status = DownloadStatus.queued,
    this.season,
    this.episode,
    this.episodeTitle,
    this.localFilePath,
    this.streamUrl,
    this.receivedBytes = 0,
    this.totalBytes = 0,
  });

  bool get hasLocalFile => localFilePath != null && localFilePath!.isNotEmpty;

  bool get isEpisode => season != null && episode != null;

  String get episodeLabel {
    if (!isEpisode) return '';
    final s = season!.toString().padLeft(2, '0');
    final e = episode!.toString().padLeft(2, '0');
    if (episodeTitle != null && episodeTitle!.trim().isNotEmpty) {
      return 'S${s}E$e • $episodeTitle';
    }
    return 'S${s}E$e';
  }

  DownloadItem copyWith({
    String? mediaId,
    String? title,
    String? typeLabel,
    String? posterUrl,
    String? quality,
    int? sizeMb,
    double? progress,
    DownloadStatus? status,
    int? season,
    int? episode,
    String? episodeTitle,
    String? localFilePath,
    String? streamUrl,
    int? receivedBytes,
    int? totalBytes,
  }) {
    return DownloadItem(
      mediaId: mediaId ?? this.mediaId,
      title: title ?? this.title,
      typeLabel: typeLabel ?? this.typeLabel,
      posterUrl: posterUrl ?? this.posterUrl,
      quality: quality ?? this.quality,
      sizeMb: sizeMb ?? this.sizeMb,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      season: season ?? this.season,
      episode: episode ?? this.episode,
      episodeTitle: episodeTitle ?? this.episodeTitle,
      localFilePath: localFilePath ?? this.localFilePath,
      streamUrl: streamUrl ?? this.streamUrl,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
    );
  }

  Map<String, dynamic> toJson() => {
        'mediaId': mediaId,
        'title': title,
        'typeLabel': typeLabel,
        'posterUrl': posterUrl,
        'quality': quality,
        'sizeMb': sizeMb,
        'progress': progress,
        'status': status.name,
        'season': season,
        'episode': episode,
        'episodeTitle': episodeTitle,
        'localFilePath': localFilePath,
        'streamUrl': streamUrl,
        'receivedBytes': receivedBytes,
        'totalBytes': totalBytes,
      };

  factory DownloadItem.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? DownloadStatus.queued.name;
    final status = DownloadStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => DownloadStatus.queued,
    );

    return DownloadItem(
      mediaId: json['mediaId']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Sans titre',
      typeLabel: json['typeLabel']?.toString() ?? 'Film',
      posterUrl: json['posterUrl']?.toString() ?? '',
      quality: json['quality']?.toString() ?? 'HD 1080p',
      sizeMb: (json['sizeMb'] is num) ? (json['sizeMb'] as num).toInt() : 650,
      progress: (json['progress'] is num)
          ? (json['progress'] as num).toDouble().clamp(0.0, 1.0)
          : 0.0,
      status: status,
      season: (json['season'] is num) ? (json['season'] as num).toInt() : null,
      episode: (json['episode'] is num) ? (json['episode'] as num).toInt() : null,
      episodeTitle: json['episodeTitle']?.toString(),
      localFilePath: json['localFilePath']?.toString(),
      streamUrl: json['streamUrl']?.toString(),
      receivedBytes:
          (json['receivedBytes'] is num) ? (json['receivedBytes'] as num).toInt() : 0,
      totalBytes:
          (json['totalBytes'] is num) ? (json['totalBytes'] as num).toInt() : 0,
    );
  }
}

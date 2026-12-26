class EpisodeItem {
  final int seasonNumber;
  final int episodeNumber;
  final String title;
  final String duration;
  final String synopsis;
  final String? thumbnailUrl;

  const EpisodeItem({
    required this.seasonNumber,
    required this.episodeNumber,
    required this.title,
    required this.duration,
    required this.synopsis,
    this.thumbnailUrl,
  });

  factory EpisodeItem.fromJson(Map<String, dynamic> json, {int season = 1}) {
    return EpisodeItem(
      seasonNumber: (json['season_number'] ?? json['season'] ?? season) as int,
      episodeNumber: (json['episode_number'] ?? json['episode'] ?? 1) as int,
      title: (json['name'] ?? json['title'] ?? 'Épisode ${json['episode_number'] ?? 1}').toString(),
      duration: json['runtime'] != null
          ? '${json['runtime']} min'
          : (json['duration']?.toString() ?? '45 min'),
      synopsis: (json['overview'] ?? json['synopsis'] ?? 'Description indisponible.').toString(),
      thumbnailUrl: json['still_path']?.toString() ?? json['thumbnail']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'season_number': seasonNumber,
        'episode_number': episodeNumber,
        'title': title,
        'duration': duration,
        'synopsis': synopsis,
        'thumbnail': thumbnailUrl,
      };
}

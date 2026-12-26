import '../core/config/api_config.dart';
import 'episode.dart';

enum MediaType {
  movie,
  series,
  anime;

  String get labelFr {
    switch (this) {
      case MediaType.movie:
        return 'Film';
      case MediaType.series:
        return 'Série';
      case MediaType.anime:
        return 'Anime';
    }
  }

  String get pluralFr {
    switch (this) {
      case MediaType.movie:
        return 'Films';
      case MediaType.series:
        return 'Séries';
      case MediaType.anime:
        return 'Animes';
    }
  }
}

class MediaItem {
  final String id;
  final String title;
  final String originalTitle;
  final MediaType type;
  final String synopsis;
  final String posterUrl;
  final String backdropUrl;
  final double rating;
  final int year;
  final String duration;
  final String quality;
  final String language;
  final List<String> genres;
  final List<EpisodeItem> episodes;
  final int seasonCount;
  final bool isFeatured;
  final double watchProgress; // 0.0 -> 1.0
  final String? directStreamUrl; // Flux direct autorisé (.mp4 / .m3u8)

  const MediaItem({
    required this.id,
    required this.title,
    this.originalTitle = '',
    required this.type,
    required this.synopsis,
    required this.posterUrl,
    required this.backdropUrl,
    required this.rating,
    required this.year,
    required this.duration,
    this.quality = 'HD',
    this.language = 'VF / VOSTFR',
    this.genres = const [],
    this.episodes = const [],
    this.seasonCount = 1,
    this.isFeatured = false,
    this.watchProgress = 0.0,
    this.directStreamUrl,
  });

  bool get hasDirectStream =>
      directStreamUrl != null && directStreamUrl!.trim().isNotEmpty;

  String embedUrl({int season = 1, int episode = 1}) {
    if (type == MediaType.movie) {
      return ApiConfig.movieEmbedUrl(id);
    }
    return ApiConfig.seriesEmbedUrl(id, season: season, episode: episode);
  }

  String sourcePageUrl() {
    switch (type) {
      case MediaType.movie:
        return ApiConfig.moviePageUrl(id);
      case MediaType.series:
        return ApiConfig.seriesPageUrl(id);
      case MediaType.anime:
        return ApiConfig.animePageUrl(id);
    }
  }

  MediaItem copyWith({
    double? watchProgress,
    List<EpisodeItem>? episodes,
    String? directStreamUrl,
  }) {
    return MediaItem(
      id: id,
      title: title,
      originalTitle: originalTitle,
      type: type,
      synopsis: synopsis,
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
      rating: rating,
      year: year,
      duration: duration,
      quality: quality,
      language: language,
      genres: genres,
      episodes: episodes ?? this.episodes,
      seasonCount: seasonCount,
      isFeatured: isFeatured,
      watchProgress: watchProgress ?? this.watchProgress,
      directStreamUrl: directStreamUrl ?? this.directStreamUrl,
    );
  }

  static String _resolveImageUrl(dynamic raw) {
    if (raw == null) return '';
    final value = raw.toString().trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    if (value.startsWith('/')) {
      return 'https://image.tmdb.org/t/p/w500$value';
    }
    return value;
  }

  factory MediaItem.fromJson(Map<String, dynamic> json, {MediaType? fallbackType}) {
    final rawType = (json['type'] ?? json['media_type'] ?? '').toString().toLowerCase();
    final MediaType resolvedType;
    if (rawType.contains('anime')) {
      resolvedType = MediaType.anime;
    } else if (rawType.contains('tv') || rawType.contains('serie') || rawType.contains('series')) {
      resolvedType = MediaType.series;
    } else if (rawType.contains('movie') || rawType.contains('film')) {
      resolvedType = MediaType.movie;
    } else {
      resolvedType = fallbackType ?? MediaType.movie;
    }

    final rawDate = (json['release_date'] ?? json['first_air_date'] ?? json['year'] ?? '').toString();
    final parsedYear = int.tryParse(rawDate.length >= 4 ? rawDate.substring(0, 4) : rawDate) ?? 2025;

    final rawRating = json['vote_average'] ?? json['rating'] ?? 7.5;
    final parsedRating = rawRating is num
        ? rawRating.toDouble()
        : (double.tryParse(rawRating.toString()) ?? 7.5);

    final rawGenres = json['genres'];
    final List<String> parsedGenres = [];
    if (rawGenres is List) {
      for (final g in rawGenres) {
        if (g is Map && g['name'] != null) {
          parsedGenres.add(g['name'].toString());
        } else if (g != null) {
          parsedGenres.add(g.toString());
        }
      }
    }

    final poster = _resolveImageUrl(json['poster_url'] ?? json['poster_path'] ?? json['poster']);
    final backdrop = _resolveImageUrl(
      json['backdrop_url'] ?? json['backdrop_path'] ?? json['backdrop'] ?? poster,
    );

    final rawId = json['tmdb_id'] ?? json['tmdbId'] ?? json['id'] ?? '0';
    final seasons = (json['number_of_seasons'] ?? json['seasons_count'] ?? 1);

    final rawStream = json['stream_url'] ??
        json['direct_url'] ??
        json['hls_url'] ??
        json['mp4_url'] ??
        json['video_url'];
    final resolvedStream = rawStream?.toString().trim();

    return MediaItem(
      id: rawId.toString(),
      title: (json['title'] ?? json['name'] ?? 'Sans titre').toString(),
      originalTitle: (json['original_title'] ?? json['original_name'] ?? '').toString(),
      type: resolvedType,
      synopsis: (json['overview'] ?? json['synopsis'] ?? json['description'] ?? 'Aucun synopsis disponible.').toString(),
      posterUrl: poster,
      backdropUrl: backdrop.isNotEmpty ? backdrop : poster,
      rating: double.parse(parsedRating.clamp(0.0, 10.0).toStringAsFixed(1)),
      year: parsedYear,
      duration: json['runtime'] != null
          ? '${json['runtime']} min'
          : (resolvedType == MediaType.movie ? '2h 05min' : '$seasons saison${seasons == 1 ? '' : 's'}'),
      quality: (json['quality'] ?? '4K / HD').toString(),
      language: (json['language'] ?? 'VF / VOSTFR').toString(),
      genres: parsedGenres.isNotEmpty ? parsedGenres : [resolvedType.labelFr],
      seasonCount: seasons is int ? seasons : (int.tryParse(seasons.toString()) ?? 1),
      isFeatured: json['featured'] == true,
      watchProgress: (json['watch_progress'] is num)
          ? (json['watch_progress'] as num).toDouble().clamp(0.0, 1.0)
          : 0.0,
      directStreamUrl:
          (resolvedStream != null && resolvedStream.isNotEmpty) ? resolvedStream : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'original_title': originalTitle,
        'type': type.name,
        'synopsis': synopsis,
        'poster_url': posterUrl,
        'backdrop_url': backdropUrl,
        'rating': rating,
        'year': year,
        'duration': duration,
        'quality': quality,
        'language': language,
        'genres': genres,
        'season_count': seasonCount,
        'featured': isFeatured,
        'watch_progress': watchProgress,
        'stream_url': directStreamUrl,
      };
}

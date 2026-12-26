class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'https://wavewatch.bond';
  static const String apiBaseUrl = '$baseUrl/api';
  static const String embedBaseUrl = 'https://wwembed.wavewatch.bond/api/v1/streaming';

  /// Endpoints candidats pour récupérer le catalogue public WaveWatch.
  /// Facilement ajustables si la structure backend évolue.
  static const String trendingMoviesPath = '/movies/trending';
  static const String popularMoviesPath = '/movies/popular';
  static const String trendingSeriesPath = '/tv-shows/trending';
  static const String popularSeriesPath = '/tv-shows/popular';
  static const String popularAnimePath = '/anime/popular';
  static const String searchPath = '/search';

  static const Duration requestTimeout = Duration(seconds: 8);

  static String movieEmbedUrl(String id) => '$embedBaseUrl/ww-movie-$id';

  static String seriesEmbedUrl(String id, {int season = 1, int episode = 1}) =>
      '$embedBaseUrl/ww-tv-$id-$season-$episode';

  static String moviePageUrl(String id) => '$baseUrl/movies/$id';
  static String seriesPageUrl(String id) => '$baseUrl/tv-shows/$id';
  static String animePageUrl(String id) => '$baseUrl/anime/$id';

  static const Map<String, String> defaultHeaders = {
    'Accept': 'application/json',
    'User-Agent': 'WaveFlixFlutter/1.0',
  };
}

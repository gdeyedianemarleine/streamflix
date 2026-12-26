import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../models/media_item.dart';
import 'seed_catalog.dart';

class CatalogResult {
  final List<MediaItem> movies;
  final List<MediaItem> series;
  final List<MediaItem> anime;
  final bool isFromLiveApi;

  const CatalogResult({
    required this.movies,
    required this.series,
    required this.anime,
    required this.isFromLiveApi,
  });

  List<MediaItem> get all => [...movies, ...series, ...anime];
}

class WaveWatchApiService {
  final http.Client _client;

  WaveWatchApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<CatalogResult> fetchCatalog() async {
    final results = await Future.wait([
      _fetchList(ApiConfig.trendingMoviesPath, MediaType.movie),
      _fetchList(ApiConfig.trendingSeriesPath, MediaType.series),
      _fetchList(ApiConfig.popularAnimePath, MediaType.anime),
    ]);

    final liveMovies = results[0];
    final liveSeries = results[1];
    final liveAnime = results[2];

    final hasLiveData =
        liveMovies.isNotEmpty || liveSeries.isNotEmpty || liveAnime.isNotEmpty;

    return CatalogResult(
      movies: liveMovies.isNotEmpty ? liveMovies : SeedCatalog.movies,
      series: liveSeries.isNotEmpty ? liveSeries : SeedCatalog.series,
      anime: liveAnime.isNotEmpty ? liveAnime : SeedCatalog.anime,
      isFromLiveApi: hasLiveData,
    );
  }

  Future<List<MediaItem>> search(String query, List<MediaItem> localCatalog) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return localCatalog;

    final live = await _fetchList(
      '${ApiConfig.searchPath}?q=${Uri.encodeQueryComponent(normalized)}',
      null,
    );
    if (live.isNotEmpty) return live;

    final q = normalized.toLowerCase();
    return localCatalog.where((item) {
      return item.title.toLowerCase().contains(q) ||
          item.originalTitle.toLowerCase().contains(q) ||
          item.synopsis.toLowerCase().contains(q) ||
          item.genres.any((g) => g.toLowerCase().contains(q));
    }).toList();
  }

  Future<List<MediaItem>> _fetchList(String path, MediaType? fallbackType) async {
    try {
      final uri = Uri.parse('${ApiConfig.apiBaseUrl}$path');
      final response = await _client
          .get(uri, headers: ApiConfig.defaultHeaders)
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      final List<dynamic> rawItems;

      if (decoded is List) {
        rawItems = decoded;
      } else if (decoded is Map<String, dynamic>) {
        final candidate = decoded['results'] ?? decoded['data'] ?? decoded['items'];
        rawItems = candidate is List ? candidate : const [];
      } else {
        return const [];
      }

      return rawItems
          .whereType<Map<String, dynamic>>()
          .map((json) => MediaItem.fromJson(json, fallbackType: fallbackType))
          .where((item) => item.title.isNotEmpty && item.id != '0')
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void dispose() {
    _client.close();
  }
}

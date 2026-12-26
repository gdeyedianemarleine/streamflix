import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../models/media_item.dart';
import 'open_stream_catalog.dart';
import 'seed_catalog.dart';
import 'smart_route_engine.dart';

class CatalogResult {
  final List<MediaItem> movies;
  final List<MediaItem> series;
  final List<MediaItem> anime;
  final bool isFromLiveApi;
  final String? errorMessage;

  const CatalogResult({
    required this.movies,
    required this.series,
    required this.anime,
    required this.isFromLiveApi,
    this.errorMessage,
  });

  List<MediaItem> get all => [...movies, ...series, ...anime];
}

/// Service API WaveFlix :
/// - Sélectionne la route la plus rapide via [SmartRouteEngine] vers
///   `CATALOG_API_URL` (ou `ApiConfig.apiBaseUrl`).
/// - Fusionne et déduplique par `id` :
///   1. `OpenStreamCatalog` (flux HTTPS MP4 directs et lisibles immédiatement)
///   2. Les résultats en direct de l'API WaveWatch
///   3. `SeedCatalog` (titres réels WaveWatch avec métadonnées complètes)
/// - Fournit une recherche illimitée (sans plafond) combinant l'API en direct
///   et le filtrage local normalisé multi-champs.
class WaveWatchApiService {
  static const String _customCatalogUrl = String.fromEnvironment(
    'CATALOG_API_URL',
    defaultValue: '',
  );

  final http.Client _client;
  final SmartRouteEngine _routeEngine;

  WaveWatchApiService({
    http.Client? client,
    SmartRouteEngine? routeEngine,
  })  : _client = client ?? http.Client(),
        _routeEngine = routeEngine ?? SmartRouteEngine();

  String get _effectiveApiBase => _customCatalogUrl.trim().isNotEmpty
      ? _customCatalogUrl.trim()
      : ApiConfig.apiBaseUrl;

  Future<String> _resolveBaseUrl() async {
    final bestRoute = await _routeEngine.selectBestRoute(
      type: 'catalog',
      fallbackUrls: [_effectiveApiBase],
    );
    return (bestRoute != null && bestRoute.healthy && bestRoute.url.isNotEmpty)
        ? bestRoute.url
        : _effectiveApiBase;
  }

  Future<CatalogResult> fetchCatalog() async {
    final baseUrl = await _resolveBaseUrl();

    final results = await Future.wait([
      _fetchList(ApiConfig.trendingMoviesPath, MediaType.movie, baseUrl: baseUrl),
      _fetchList(ApiConfig.trendingSeriesPath, MediaType.series, baseUrl: baseUrl),
      _fetchList(ApiConfig.popularAnimePath, MediaType.anime, baseUrl: baseUrl),
    ]);

    final liveMovies = results[0];
    final liveSeries = results[1];
    final liveAnime = results[2];

    final hasLive =
        liveMovies.isNotEmpty || liveSeries.isNotEmpty || liveAnime.isNotEmpty;

    return CatalogResult(
      movies: _mergeUniqueById([
        OpenStreamCatalog.movies,
        liveMovies,
        SeedCatalog.movies,
      ]),
      series: _mergeUniqueById([
        OpenStreamCatalog.series,
        liveSeries,
        SeedCatalog.series,
      ]),
      anime: _mergeUniqueById([
        OpenStreamCatalog.anime,
        liveAnime,
        SeedCatalog.anime,
      ]),
      isFromLiveApi: hasLive,
      errorMessage: null,
    );
  }

  /// Recherche illimitée (aucun plafond de résultats) combinant les résultats
  /// de l'API distante et un filtrage local instantané normalisé sur le titre,
  /// titre original, synopsis, genres, année et langue.
  Future<List<MediaItem>> search(
    String query,
    List<MediaItem> localCatalog,
  ) async {
    final trimmed = query.trim();
    final combinedLocal = _mergeUniqueById([
      OpenStreamCatalog.all,
      localCatalog,
      SeedCatalog.all,
    ]);

    if (trimmed.isEmpty) {
      return combinedLocal;
    }

    final normalizedQuery = _normalize(trimmed);
    final tokens = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final localMatches = combinedLocal.where((item) {
      return _matchesQuery(item, normalizedQuery, tokens);
    }).toList();

    final baseUrl = await _resolveBaseUrl();
    final live = await _fetchList(
      '${ApiConfig.searchPath}?q=${Uri.encodeQueryComponent(trimmed)}',
      null,
      baseUrl: baseUrl,
    );

    final merged = _mergeUniqueById([
      live.where((item) => item.hasDirectStream).toList(),
      localMatches.where((item) => item.hasDirectStream).toList(),
      live,
      localMatches,
    ]);

    merged.sort((a, b) => _relevanceScore(b, normalizedQuery, tokens)
        .compareTo(_relevanceScore(a, normalizedQuery, tokens)));

    return merged;
  }

  bool _matchesQuery(
    MediaItem item,
    String normalizedQuery,
    List<String> tokens,
  ) {
    final haystack = _buildSearchHaystack(item);
    if (haystack.contains(normalizedQuery)) return true;
    if (tokens.isEmpty) return false;
    return tokens.every(haystack.contains);
  }

  String _buildSearchHaystack(MediaItem item) {
    return _normalize(
      '${item.title} '
      '${item.originalTitle} '
      '${item.synopsis} '
      '${item.genres.join(' ')} '
      '${item.year} '
      '${item.language} '
      '${item.type.labelFr} '
      '${item.type.pluralFr}',
    );
  }

  int _relevanceScore(
    MediaItem item,
    String normalizedQuery,
    List<String> tokens,
  ) {
    var score = 0;
    final title = _normalize(item.title);
    final original = _normalize(item.originalTitle);
    final genres = _normalize(item.genres.join(' '));
    final synopsis = _normalize(item.synopsis);
    final year = item.year.toString();
    final language = _normalize(item.language);

    if (item.hasDirectStream) score += 20;
    if (title == normalizedQuery || original == normalizedQuery) {
      score += 120;
    } else if (title.startsWith(normalizedQuery) ||
        original.startsWith(normalizedQuery)) {
      score += 80;
    } else if (title.contains(normalizedQuery) ||
        original.contains(normalizedQuery)) {
      score += 50;
    }

    if (genres.contains(normalizedQuery)) score += 30;
    if (year == normalizedQuery) score += 25;
    if (language.contains(normalizedQuery)) score += 15;
    if (synopsis.contains(normalizedQuery)) score += 10;

    for (final token in tokens) {
      if (title.contains(token) || original.contains(token)) score += 12;
      if (genres.contains(token)) score += 6;
      if (year.contains(token)) score += 5;
      if (language.contains(token)) score += 3;
      if (synopsis.contains(token)) score += 2;
    }

    return score;
  }

  /// Fusionne plusieurs listes en conservant l'ordre de priorité (flux directs
  /// en premier) et en dédupliquant strictement par `id`.
  static List<MediaItem> _mergeUniqueById(List<List<MediaItem>> sources) {
    final map = <String, MediaItem>{};
    for (final list in sources) {
      for (final item in list) {
        final existing = map[item.id];
        if (existing == null) {
          map[item.id] = item;
        } else if (!existing.hasDirectStream && item.hasDirectStream) {
          map[item.id] = existing.copyWith(directStreamUrl: item.directStreamUrl);
        }
      }
    }
    return map.values.toList();
  }

  static String _normalize(String input) {
    var s = input.toLowerCase().trim();
    const replacements = {
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'å': 'a',
      'æ': 'ae',
      'ç': 'c',
      'è': 'e',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'ì': 'i',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ñ': 'n',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'œ': 'oe',
      'ù': 'u',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
      'ý': 'y',
      'ÿ': 'y',
    };
    replacements.forEach((accent, plain) {
      s = s.replaceAll(accent, plain);
    });
    return s;
  }

  Future<List<MediaItem>> _fetchList(
    String path,
    MediaType? fallbackType, {
    String? baseUrl,
  }) async {
    final targetBase = baseUrl ?? _effectiveApiBase;
    try {
      final uri = Uri.parse('$targetBase$path');
      final response = await _client
          .get(uri, headers: ApiConfig.defaultHeaders)
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        unawaited(_routeEngine.reportFailure(targetBase, type: 'catalog'));
        return const [];
      }

      final decoded = jsonDecode(response.body);
      final List<dynamic> rawItems;

      if (decoded is List) {
        rawItems = decoded;
      } else if (decoded is Map<String, dynamic>) {
        final candidate =
            decoded['results'] ?? decoded['data'] ?? decoded['items'];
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
    _routeEngine.dispose();
    _client.close();
  }
}

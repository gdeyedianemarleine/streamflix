import 'package:flutter/foundation.dart';

import '../models/media_item.dart';
import '../services/my_list_service.dart';
import '../services/seed_catalog.dart';
import '../services/wavewatch_api_service.dart';

class AppState extends ChangeNotifier {
  final WaveWatchApiService _apiService;
  final MyListService _myListService;

  AppState({
    WaveWatchApiService? apiService,
    MyListService? myListService,
  })  : _apiService = apiService ?? WaveWatchApiService(),
        _myListService = myListService ?? MyListService();

  bool _isLoading = true;
  bool _isFromLiveApi = false;
  bool _isSearching = false;
  String? _errorMessage;

  List<MediaItem> _movies = SeedCatalog.movies;
  List<MediaItem> _series = SeedCatalog.series;
  List<MediaItem> _anime = SeedCatalog.anime;
  List<MediaItem> _searchResults = const [];
  Set<String> _myListIds = {};
  Map<String, double> _watchProgress = {};

  String _selectedGenre = 'Tout';
  String _searchQuery = '';

  bool get isLoading => _isLoading;
  bool get isFromLiveApi => _isFromLiveApi;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;

  List<MediaItem> get movies => _movies.map(_applyProgress).toList();
  List<MediaItem> get series => _series.map(_applyProgress).toList();
  List<MediaItem> get anime => _anime.map(_applyProgress).toList();
  List<MediaItem> get allMedia => [...movies, ...series, ...anime];

  List<MediaItem> get featuredItems {
    final featured = allMedia.where((m) => m.isFeatured).toList();
    return featured.isNotEmpty ? featured : allMedia.take(3).toList();
  }

  List<MediaItem> get myList =>
      allMedia.where((item) => _myListIds.contains(item.id)).toList();

  List<MediaItem> get continueWatching {
    final items = allMedia
        .where((item) => (_watchProgress[item.id] ?? 0) > 0.02)
        .toList();
    items.sort((a, b) =>
        (_watchProgress[b.id] ?? 0).compareTo(_watchProgress[a.id] ?? 0));
    return items;
  }

  List<String> get availableGenres {
    final genres = <String>{'Tout'};
    for (final item in allMedia) {
      genres.addAll(item.genres);
    }
    return genres.toList();
  }

  String get selectedGenre => _selectedGenre;
  String get searchQuery => _searchQuery;
  List<MediaItem> get searchResults => _searchResults;

  MediaItem _applyProgress(MediaItem item) {
    final progress = _watchProgress[item.id];
    if (progress == null) return item;
    return item.copyWith(watchProgress: progress);
  }

  bool isInMyList(String id) => _myListIds.contains(id);

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final savedIds = await _myListService.loadMyListIds();
      final savedProgress = await _myListService.loadWatchProgress();
      _myListIds = savedIds;
      _watchProgress = savedProgress;

      final catalog = await _apiService.fetchCatalog();
      _movies = catalog.movies;
      _series = catalog.series;
      _anime = catalog.anime;
      _isFromLiveApi = catalog.isFromLiveApi;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Impossible de charger les données en direct.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => init();

  void setGenre(String genre) {
    _selectedGenre = genre;
    notifyListeners();
  }

  List<MediaItem> filterByGenre(List<MediaItem> source) {
    if (_selectedGenre == 'Tout') return source;
    return source
        .where((item) => item.genres.contains(_selectedGenre))
        .toList();
  }

  Future<void> toggleMyList(MediaItem item) async {
    if (_myListIds.contains(item.id)) {
      _myListIds.remove(item.id);
    } else {
      _myListIds.add(item.id);
    }
    notifyListeners();
    await _myListService.saveMyListIds(_myListIds);
  }

  Future<void> markAsWatching(MediaItem item, {double progress = 0.25}) async {
    _watchProgress[item.id] = progress.clamp(0.05, 0.98);
    notifyListeners();
    await _myListService.saveWatchProgress(_watchProgress);
  }

  Future<void> removeFromHistory(String id) async {
    _watchProgress.remove(id);
    notifyListeners();
    await _myListService.saveWatchProgress(_watchProgress);
  }

  Future<void> performSearch(String query) async {
    _searchQuery = query;
    if (query.trim().isEmpty) {
      _searchResults = const [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    final results = await _apiService.search(query, allMedia);
    if (_searchQuery == query) {
      _searchResults = results.map(_applyProgress).toList();
      _isSearching = false;
      notifyListeners();
    }
  }

  List<MediaItem> similarTo(MediaItem current) {
    return allMedia
        .where((item) =>
            item.id != current.id &&
            (item.type == current.type ||
                item.genres.any((g) => current.genres.contains(g))))
        .take(8)
        .toList();
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}

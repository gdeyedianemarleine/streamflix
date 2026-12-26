import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/download_item.dart';
import '../models/media_item.dart';

class DownloadsState extends ChangeNotifier {
  static const String _itemsKey = 'waveflix_downloads_items';
  static const String _smartDownloadsKey = 'waveflix_smart_downloads';
  static const String _wifiOnlyKey = 'waveflix_downloads_wifi_only';

  final int totalStorageMb;
  final List<DownloadItem> _items = [];
  final Map<String, Timer> _timers = {};

  bool _smartDownloads = true;
  bool _wifiOnly = true;
  bool _initialized = false;

  DownloadsState({this.totalStorageMb = 10240});

  List<DownloadItem> get items => List.unmodifiable(_items);
  bool get smartDownloads => _smartDownloads;
  bool get wifiOnly => _wifiOnly;
  bool get isInitialized => _initialized;

  int get usedStorageMb {
    double total = 0;
    for (final item in _items) {
      if (item.status == DownloadStatus.completed) {
        total += item.sizeMb;
      } else {
        total += item.sizeMb * item.progress;
      }
    }
    return total.round();
  }

  double get storageRatio =>
      totalStorageMb <= 0 ? 0.0 : (usedStorageMb / totalStorageMb).clamp(0.0, 1.0);

  DownloadItem? getByMediaId(String mediaId) {
    for (final item in _items) {
      if (item.mediaId == mediaId) return item;
    }
    return null;
  }

  bool isDownloaded(String mediaId) {
    final item = getByMediaId(mediaId);
    return item != null && item.status == DownloadStatus.completed;
  }

  bool isDownloading(String mediaId) {
    final item = getByMediaId(mediaId);
    return item != null && item.status == DownloadStatus.downloading;
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _smartDownloads = prefs.getBool(_smartDownloadsKey) ?? true;
      _wifiOnly = prefs.getBool(_wifiOnlyKey) ?? true;

      final raw = prefs.getString(_itemsKey);
      _items.clear();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              final item = DownloadItem.fromJson(entry);
              // Any download that was mid-flight before restart is marked paused.
              if (item.status == DownloadStatus.downloading) {
                _items.add(item.copyWith(status: DownloadStatus.paused));
              } else {
                _items.add(item);
              }
            }
          }
        }
      }
    } catch (_) {
      // Keep default empty list on corrupted cache.
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_smartDownloadsKey, _smartDownloads);
      await prefs.setBool(_wifiOnlyKey, _wifiOnly);
      final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
      await prefs.setString(_itemsKey, encoded);
    } catch (_) {
      // Ignore persistence errors to keep UI responsive.
    }
  }

  int _estimateSizeMb(MediaItem item, String quality) {
    final base = item.type == MediaType.movie ? 1450 : 480;
    final hashOffset = item.id.hashCode.abs() % 280;
    if (quality.contains('4K')) return ((base + hashOffset) * 1.8).round();
    if (quality.contains('720')) return ((base + hashOffset) * 0.65).round();
    return base + hashOffset;
  }

  Future<void> startDownload(
    MediaItem item, {
    int? season,
    int? episode,
    String? episodeTitle,
    String quality = 'HD 1080p',
  }) async {
    final existingIndex = _items.indexWhere((d) => d.mediaId == item.id);
    if (existingIndex != -1) {
      final existing = _items[existingIndex];
      if (existing.status == DownloadStatus.completed) return;
      if (existing.status == DownloadStatus.paused ||
          existing.status == DownloadStatus.queued) {
        resumeDownload(item.id);
      }
      return;
    }

    final downloadItem = DownloadItem(
      mediaId: item.id,
      title: item.title,
      typeLabel: item.type.labelFr,
      posterUrl: item.posterUrl,
      quality: quality,
      sizeMb: _estimateSizeMb(item, quality),
      progress: 0.04,
      status: DownloadStatus.downloading,
      season: season,
      episode: episode,
      episodeTitle: episodeTitle,
    );

    _items.insert(0, downloadItem);
    notifyListeners();
    await _persist();
    _startProgressTimer(item.id);
  }

  void _startProgressTimer(String mediaId) {
    _timers[mediaId]?.cancel();
    _timers[mediaId] = Timer.periodic(const Duration(milliseconds: 220), (timer) {
      final index = _items.indexWhere((d) => d.mediaId == mediaId);
      if (index == -1) {
        timer.cancel();
        _timers.remove(mediaId);
        return;
      }

      final current = _items[index];
      if (current.status != DownloadStatus.downloading) {
        timer.cancel();
        _timers.remove(mediaId);
        return;
      }

      final nextProgress = (current.progress + 0.06).clamp(0.0, 1.0);
      if (nextProgress >= 1.0) {
        _items[index] = current.copyWith(
          progress: 1.0,
          status: DownloadStatus.completed,
        );
        timer.cancel();
        _timers.remove(mediaId);
        notifyListeners();
        _persist();
      } else {
        _items[index] = current.copyWith(progress: nextProgress);
        notifyListeners();
      }
    });
  }

  void pauseDownload(String mediaId) {
    final index = _items.indexWhere((d) => d.mediaId == mediaId);
    if (index == -1) return;
    final current = _items[index];
    if (current.status != DownloadStatus.downloading) return;

    _timers[mediaId]?.cancel();
    _timers.remove(mediaId);
    _items[index] = current.copyWith(status: DownloadStatus.paused);
    notifyListeners();
    _persist();
  }

  void resumeDownload(String mediaId) {
    final index = _items.indexWhere((d) => d.mediaId == mediaId);
    if (index == -1) return;
    final current = _items[index];
    if (current.status == DownloadStatus.completed ||
        current.status == DownloadStatus.downloading) {
      return;
    }

    _items[index] = current.copyWith(status: DownloadStatus.downloading);
    notifyListeners();
    _persist();
    _startProgressTimer(mediaId);
  }

  void removeDownload(String mediaId) {
    _timers[mediaId]?.cancel();
    _timers.remove(mediaId);
    _items.removeWhere((d) => d.mediaId == mediaId);
    notifyListeners();
    _persist();
  }

  void clearAll() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _items.clear();
    notifyListeners();
    _persist();
  }

  void setSmartDownloads(bool value) {
    if (_smartDownloads == value) return;
    _smartDownloads = value;
    notifyListeners();
    _persist();
  }

  void setWifiOnly(bool value) {
    if (_wifiOnly == value) return;
    _wifiOnly = value;
    notifyListeners();
    _persist();
  }

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    super.dispose();
  }
}

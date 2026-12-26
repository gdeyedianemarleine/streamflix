import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/download_item.dart';
import '../models/media_item.dart';

/// Gestionnaire de téléchargements hors-ligne WaveFlix :
/// - Si le média dispose d'une URL directe autorisée (`directStreamUrl` MP4/flux),
///   télécharge réellement le fichier dans le stockage interne de l'application
///   sans lien externe ni redirection.
/// - Sinon, suit l'état de file d'attente / démo locale pour les fiches catalogue.
class DownloadsState extends ChangeNotifier {
  static const String _itemsKey = 'waveflix_downloads_items';
  static const String _smartDownloadsKey = 'waveflix_smart_downloads';
  static const String _wifiOnlyKey = 'waveflix_downloads_wifi_only';

  final int totalStorageMb;
  final List<DownloadItem> _items = [];
  final Map<String, Timer> _timers = {};
  final Map<String, StreamSubscription<List<int>>> _activeStreams = {};
  final Map<String, http.Client> _activeClients = {};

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
      // Ignore corrupted cache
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
      // Keep UI responsive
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

    final directUrl = item.hasDirectStream ? item.directStreamUrl!.trim() : null;

    final downloadItem = DownloadItem(
      mediaId: item.id,
      title: item.title,
      typeLabel: item.type.labelFr,
      posterUrl: item.posterUrl,
      quality: quality,
      sizeMb: _estimateSizeMb(item, quality),
      progress: directUrl != null ? 0.0 : 0.04,
      status: DownloadStatus.downloading,
      season: season,
      episode: episode,
      episodeTitle: episodeTitle,
      streamUrl: directUrl,
    );

    _items.insert(0, downloadItem);
    notifyListeners();
    await _persist();

    if (directUrl != null && !kIsWeb) {
      await _startRealHttpDownload(item.id, directUrl);
    } else {
      _startProgressTimer(item.id);
    }
  }

  Future<void> _startRealHttpDownload(String mediaId, String url) async {
    _cancelActiveJob(mediaId);
    final client = http.Client();
    _activeClients[mediaId] = client;

    IOSink? sink;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${docsDir.path}/waveflix_downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final uri = Uri.parse(url);
      final ext = uri.path.toLowerCase().endsWith('.m3u8') ? 'm3u8' : 'mp4';
      final file = File('${downloadsDir.path}/wf_$mediaId.$ext');
      sink = file.openWrite();

      final request = http.Request('GET', uri);
      final streamedResponse = await client.send(request);
      if (streamedResponse.statusCode != 200) {
        await sink.close();
        _cancelActiveJob(mediaId);
        _markPaused(mediaId);
        return;
      }

      final totalBytes = streamedResponse.contentLength ?? 0;
      var receivedBytes = 0;
      var lastEmit = DateTime.now();

      final sub = streamedResponse.stream.listen(
        (chunk) {
          sink?.add(chunk);
          receivedBytes += chunk.length;

          final now = DateTime.now();
          if (now.difference(lastEmit).inMilliseconds >= 150) {
            lastEmit = now;
            final idx = _items.indexWhere((d) => d.mediaId == mediaId);
            if (idx != -1) {
              final progress = totalBytes > 0
                  ? (receivedBytes / totalBytes).clamp(0.0, 0.99)
                  : 0.5;
              final sizeMb = totalBytes > 0
                  ? (totalBytes / (1024 * 1024)).ceil()
                  : _items[idx].sizeMb;
              _items[idx] = _items[idx].copyWith(
                progress: progress,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                sizeMb: sizeMb > 0 ? sizeMb : _items[idx].sizeMb,
                localFilePath: file.path,
              );
              notifyListeners();
            }
          }
        },
        onDone: () async {
          await sink?.flush();
          await sink?.close();
          _activeStreams.remove(mediaId);
          _activeClients.remove(mediaId)?.close();

          final idx = _items.indexWhere((d) => d.mediaId == mediaId);
          if (idx != -1) {
            final finalMb = (receivedBytes / (1024 * 1024)).ceil();
            _items[idx] = _items[idx].copyWith(
              progress: 1.0,
              status: DownloadStatus.completed,
              receivedBytes: receivedBytes,
              totalBytes: totalBytes > 0 ? totalBytes : receivedBytes,
              sizeMb: finalMb > 0 ? finalMb : _items[idx].sizeMb,
              localFilePath: file.path,
            );
            notifyListeners();
            await _persist();
          }
        },
        onError: (_) async {
          await sink?.close();
          _cancelActiveJob(mediaId);
          _markPaused(mediaId);
        },
        cancelOnError: true,
      );

      _activeStreams[mediaId] = sub;
    } catch (_) {
      await sink?.close();
      _cancelActiveJob(mediaId);
      _markPaused(mediaId);
    }
  }

  void _markPaused(String mediaId) {
    final idx = _items.indexWhere((d) => d.mediaId == mediaId);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(status: DownloadStatus.paused);
    notifyListeners();
    _persist();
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

  void _cancelActiveJob(String mediaId) {
    _timers.remove(mediaId)?.cancel();
    _activeStreams.remove(mediaId)?.cancel();
    _activeClients.remove(mediaId)?.close();
  }

  void pauseDownload(String mediaId) {
    final index = _items.indexWhere((d) => d.mediaId == mediaId);
    if (index == -1) return;
    final current = _items[index];
    if (current.status != DownloadStatus.downloading) return;

    _cancelActiveJob(mediaId);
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

    if (current.streamUrl != null && current.streamUrl!.isNotEmpty && !kIsWeb) {
      _startRealHttpDownload(mediaId, current.streamUrl!);
    } else {
      _startProgressTimer(mediaId);
    }
  }

  void removeDownload(String mediaId) {
    _cancelActiveJob(mediaId);
    final idx = _items.indexWhere((d) => d.mediaId == mediaId);
    if (idx != -1) {
      final path = _items[idx].localFilePath;
      if (path != null && path.isNotEmpty && !kIsWeb) {
        final file = File(path);
        if (file.existsSync()) {
          file.deleteSync();
        }
      }
      _items.removeAt(idx);
    }
    notifyListeners();
    _persist();
  }

  void clearAll() {
    for (final key in [..._timers.keys, ..._activeStreams.keys, ..._activeClients.keys]) {
      _cancelActiveJob(key);
    }
    for (final item in _items) {
      final path = item.localFilePath;
      if (path != null && path.isNotEmpty && !kIsWeb) {
        final file = File(path);
        if (file.existsSync()) {
          file.deleteSync();
        }
      }
    }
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
    for (final key in [..._timers.keys, ..._activeStreams.keys, ..._activeClients.keys]) {
      _cancelActiveJob(key);
    }
    super.dispose();
  }
}
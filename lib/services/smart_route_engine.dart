import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Représente l'état mesuré d'une route de données ou de streaming WaveFlix.
class RouteHealth {
  final String id;
  final String name;
  final String url;
  final int latencyMs;
  final bool healthy;

  const RouteHealth({
    required this.id,
    required this.name,
    required this.url,
    required this.latencyMs,
    required this.healthy,
  });

  factory RouteHealth.fromJson(Map<String, dynamic> json) {
    return RouteHealth(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Route WaveFlix').toString(),
      url: (json['url'] ?? '').toString(),
      latencyMs: (json['latencyMs'] is num)
          ? (json['latencyMs'] as num).toInt()
          : 999,
      healthy: json['healthy'] != false,
    );
  }
}

/// Moteur client WaveFlix qui sélectionne automatiquement la route la plus
/// rapide (backend `/api/routes/best` ou mesure locale parallèle en secours)
/// afin d'assurer un chargement fluide et une lecture continue.
class SmartRouteEngine {
  static const String _backendBaseUrl = String.fromEnvironment(
    'PAYMENTS_BACKEND_URL',
    defaultValue: '',
  );

  final http.Client _client;
  final Map<String, int> _failures = {};
  RouteHealth? _cachedBestStream;
  DateTime? _lastProbe;

  SmartRouteEngine({http.Client? client}) : _client = client ?? http.Client();

  RouteHealth? get cachedBestStream => _cachedBestStream;

  /// Interroge le moteur backend WaveFlix pour obtenir la meilleure route.
  /// En cas d'absence de backend configuré, mesure directement les routes locales.
  Future<RouteHealth?> selectBestRoute({
    String type = 'stream',
    List<String> fallbackUrls = const [],
  }) async {
    if (_cachedBestStream != null &&
        _lastProbe != null &&
        DateTime.now().difference(_lastProbe!) < const Duration(seconds: 60)) {
      return _cachedBestStream;
    }

    if (_backendBaseUrl.trim().isNotEmpty) {
      try {
        final uri = Uri.parse(
          '${_backendBaseUrl.trim()}/api/routes/best?type=$type',
        );
        final res = await _client.get(uri).timeout(const Duration(seconds: 3));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final best = decoded['best'];
          if (best is Map<String, dynamic>) {
            final route = RouteHealth.fromJson(best);
            _cachedBestStream = route;
            _lastProbe = DateTime.now();
            return route;
          }
        }
      } catch (_) {
        // Bascule sur la mesure client directe ci-dessous.
      }
    }

    if (fallbackUrls.isEmpty) return null;

    final probes = await Future.wait(fallbackUrls.map(_probeUrl));
    probes.sort((a, b) {
      final scoreA = a.latencyMs +
          (a.healthy ? 0 : 15000) +
          ((_failures[a.url] ?? 0) * 800);
      final scoreB = b.latencyMs +
          (b.healthy ? 0 : 15000) +
          ((_failures[b.url] ?? 0) * 800);
      return scoreA.compareTo(scoreB);
    });

    _cachedBestStream = probes.first;
    _lastProbe = DateTime.now();
    return _cachedBestStream;
  }

  Future<RouteHealth> _probeUrl(String url) async {
    final sw = Stopwatch()..start();
    try {
      final res = await _client
          .head(Uri.parse(url))
          .timeout(const Duration(milliseconds: 2200));
      sw.stop();
      final ok = res.statusCode < 500;
      if (ok) _failures.remove(url);
      return RouteHealth(
        id: url.hashCode.abs().toString(),
        name: 'Route WaveFlix',
        url: url,
        latencyMs: sw.elapsedMilliseconds,
        healthy: ok,
      );
    } catch (_) {
      sw.stop();
      _failures[url] = (_failures[url] ?? 0) + 1;
      return RouteHealth(
        id: url.hashCode.abs().toString(),
        name: 'Route WaveFlix',
        url: url,
        latencyMs: sw.elapsedMilliseconds,
        healthy: false,
      );
    }
  }

  /// Signale une erreur sur une route pour basculer immédiatement au miroir suivant.
  Future<void> reportFailure(String url, {String type = 'stream'}) async {
    _failures[url] = (_failures[url] ?? 0) + 1;
    _cachedBestStream = null;
    _lastProbe = null;

    if (_backendBaseUrl.trim().isNotEmpty) {
      try {
        await _client
            .post(
              Uri.parse('${_backendBaseUrl.trim()}/api/routes/report'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'url': url, 'type': type}),
            )
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // Silencieux : ne jamais bloquer la lecture.
      }
    }
  }

  void dispose() {
    _client.close();
  }
}

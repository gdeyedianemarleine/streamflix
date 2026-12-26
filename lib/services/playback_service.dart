import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Typed player preferences persisted across playback sessions.
class PlayerPreferences {
  const PlayerPreferences({
    this.speed = 1.0,
    this.audio = 'auto',
    this.subtitle = 'off',
    this.quality = 'auto',
    this.autoRetry = true,
  });

  final double speed;
  final String audio;
  final String subtitle;
  final String quality;
  final bool autoRetry;

  PlayerPreferences copyWith({
    double? speed,
    String? audio,
    String? subtitle,
    String? quality,
    bool? autoRetry,
  }) {
    return PlayerPreferences(
      speed: speed ?? this.speed,
      audio: audio ?? this.audio,
      subtitle: subtitle ?? this.subtitle,
      quality: quality ?? this.quality,
      autoRetry: autoRetry ?? this.autoRetry,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'speed': speed,
      'audio': audio,
      'subtitle': subtitle,
      'quality': quality,
      'autoRetry': autoRetry,
    };
  }

  factory PlayerPreferences.fromJson(Map<String, dynamic> json) {
    final rawSpeed = json['speed'];
    final parsedSpeed = rawSpeed is num && rawSpeed > 0
        ? rawSpeed.toDouble().clamp(0.25, 4.0)
        : 1.0;

    return PlayerPreferences(
      speed: parsedSpeed,
      audio: json['audio'] is String && (json['audio'] as String).isNotEmpty
          ? json['audio'] as String
          : 'auto',
      subtitle:
          json['subtitle'] is String && (json['subtitle'] as String).isNotEmpty
              ? json['subtitle'] as String
              : 'off',
      quality:
          json['quality'] is String && (json['quality'] as String).isNotEmpty
              ? json['quality'] as String
              : 'auto',
      autoRetry: json['autoRetry'] is bool ? json['autoRetry'] as bool : true,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlayerPreferences &&
        other.speed == speed &&
        other.audio == audio &&
        other.subtitle == subtitle &&
        other.quality == quality &&
        other.autoRetry == autoRetry;
  }

  @override
  int get hashCode => Object.hash(speed, audio, subtitle, quality, autoRetry);

  @override
  String toString() {
    return 'PlayerPreferences(speed: $speed, audio: $audio, '
        'subtitle: $subtitle, quality: $quality, autoRetry: $autoRetry)';
  }
}

/// Persists playback resume positions, player settings, and provides
/// exponential-backoff retry execution for resilient streaming.
class PlaybackService {
  PlaybackService({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _positionPrefix = 'wf_playback_pos_';
  static const String _playerPrefsKey = 'wf_player_prefs';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ??= await SharedPreferences.getInstance();

  String _positionKey(String mediaId) => '$_positionPrefix$mediaId';

  /// Saves the playback [position] for [mediaId], clamped within `[Duration.zero, duration]`.
  Future<void> savePosition(
    String mediaId,
    Duration position,
    Duration duration,
  ) async {
    if (mediaId.isEmpty) return;

    var safeMs = position.inMilliseconds;
    if (safeMs < 0) safeMs = 0;

    final durationMs = duration.inMilliseconds;
    if (durationMs > 0 && safeMs > durationMs) {
      safeMs = durationMs;
    }

    final prefs = await _instance;
    final payload = jsonEncode(<String, dynamic>{
      'positionMs': safeMs,
      'durationMs': durationMs > 0 ? durationMs : 0,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    await prefs.setString(_positionKey(mediaId), payload);
  }

  /// Loads the saved playback position for [mediaId], or [Duration.zero] if absent.
  Future<Duration> loadPosition(String mediaId) async {
    if (mediaId.isEmpty) return Duration.zero;

    final prefs = await _instance;
    final raw = prefs.getString(_positionKey(mediaId));
    if (raw == null || raw.isEmpty) return Duration.zero;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final ms = decoded['positionMs'];
        if (ms is num && ms > 0) {
          return Duration(milliseconds: ms.toInt());
        }
      }
    } catch (_) {
      return Duration.zero;
    }
    return Duration.zero;
  }

  /// Clears any saved playback position for [mediaId].
  Future<void> clearPosition(String mediaId) async {
    if (mediaId.isEmpty) return;
    final prefs = await _instance;
    await prefs.remove(_positionKey(mediaId));
  }

  /// Updates persisted player preferences, merging any non-null fields with
  /// the existing stored values.
  Future<void> savePlayerPrefs({
    double? speed,
    String? audio,
    String? subtitle,
    String? quality,
    bool? autoRetry,
  }) async {
    final current = await loadPlayerPrefs();
    final updated = current.copyWith(
      speed: speed != null ? speed.clamp(0.25, 4.0).toDouble() : null,
      audio: audio,
      subtitle: subtitle,
      quality: quality,
      autoRetry: autoRetry,
    );

    final prefs = await _instance;
    await prefs.setString(_playerPrefsKey, jsonEncode(updated.toJson()));
  }

  /// Loads the persisted [PlayerPreferences], falling back to defaults.
  Future<PlayerPreferences> loadPlayerPrefs() async {
    final prefs = await _instance;
    final raw = prefs.getString(_playerPrefsKey);
    if (raw == null || raw.isEmpty) return const PlayerPreferences();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return PlayerPreferences.fromJson(decoded);
      }
    } catch (_) {
      return const PlayerPreferences();
    }
    return const PlayerPreferences();
  }

  /// Runs [action] up to [maxAttempts] times using exponential backoff starting
  /// at [baseDelay] (`baseDelay * 2^(attempt - 1)`).
  Future<T> runWithRetry<T>(
    Future<T> Function() action, {
    int maxAttempts = 3,
    Duration baseDelay = const Duration(milliseconds: 500),
  }) async {
    if (maxAttempts < 1) {
      throw ArgumentError.value(
        maxAttempts,
        'maxAttempts',
        'Must be at least 1',
      );
    }

    var delay = baseDelay.isNegative ? Duration.zero : baseDelay;
    Object? lastError;
    StackTrace? lastStackTrace;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await action();
      } catch (error, stackTrace) {
        lastError = error;
        lastStackTrace = stackTrace;
        if (attempt == maxAttempts) {
          break;
        }
        if (delay > Duration.zero) {
          await Future<void>.delayed(delay);
          delay *= 2;
        }
      }
    }

    Error.throwWithStackTrace(lastError!, lastStackTrace!);
  }
}

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../models/audio_track.dart';

class AudioState extends ChangeNotifier {
  final Random _random = Random();

  VideoPlayerController? _controller;
  Timer? _sleepTimer;
  DateTime? _sleepTargetTime;

  List<AudioTrack> _queue = List<AudioTrack>.from(AudioCatalog.all);
  AudioTrack? _currentTrack;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isRepeat = false;
  bool _isShuffle = false;
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  int? _sleepTimerMinutes;
  String? _errorMessage;

  int _loadToken = 0;
  bool _isHandlingCompletion = false;
  bool _isDisposed = false;
  DateTime _lastProgressNotify = DateTime.fromMillisecondsSinceEpoch(0);

  List<AudioTrack> get queue => List.unmodifiable(_queue);
  AudioTrack? get currentTrack => _currentTrack;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get isRepeat => _isRepeat;
  bool get isShuffle => _isShuffle;
  double get speed => _speed;
  Duration get position => _position;
  Duration get duration => _duration;
  int? get sleepTimerMinutes => _sleepTimerMinutes;
  String? get errorMessage => _errorMessage;

  double get progress {
    final totalMs = _duration.inMilliseconds;
    if (totalMs <= 0) return 0.0;
    return (_position.inMilliseconds / totalMs).clamp(0.0, 1.0).toDouble();
  }

  Duration? get sleepTimerRemaining {
    if (_sleepTargetTime == null) return null;
    final remaining = _sleepTargetTime!.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  int get currentIndex {
    if (_currentTrack == null) return -1;
    return _queue.indexWhere((t) => t.id == _currentTrack!.id);
  }

  Future<void> playTrack(
    AudioTrack track, {
    List<AudioTrack>? fromQueue,
  }) async {
    if (fromQueue != null && fromQueue.isNotEmpty) {
      _queue = List<AudioTrack>.from(fromQueue);
      if (!_queue.any((t) => t.id == track.id)) {
        _queue.insert(0, track);
      }
    } else if (_queue.isEmpty) {
      _queue = List<AudioTrack>.from(AudioCatalog.all);
    } else if (!_queue.any((t) => t.id == track.id)) {
      _queue = [..._queue, track];
    }

    // If tapping the currently loaded track while paused/playing without error, toggle.
    if (_currentTrack?.id == track.id &&
        _controller != null &&
        _controller!.value.isInitialized &&
        _errorMessage == null) {
      await togglePlayPause();
      return;
    }

    final token = ++_loadToken;
    _isHandlingCompletion = false;
    _currentTrack = track;
    _isBuffering = true;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _errorMessage = null;
    _safeNotify();

    await _disposeController();
    if (_isDisposed || token != _loadToken) return;

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(track.streamUrl),
      videoPlayerOptions: const VideoPlayerOptions(
        allowBackgroundPlayback: true,
        mixWithOthers: false,
      ),
    );
    _controller = controller;

    try {
      await controller.initialize();
      if (_isDisposed || token != _loadToken) {
        await controller.dispose();
        return;
      }

      controller.addListener(_onControllerUpdate);
      await controller.setLooping(_isRepeat);
      if (_speed != 1.0) {
        await controller.setPlaybackSpeed(_speed);
      }
      await controller.play();

      if (_isDisposed || token != _loadToken) return;

      final value = controller.value;
      _duration = value.duration;
      _position = value.position;
      _isPlaying = value.isPlaying;
      _isBuffering = value.isBuffering;
      _errorMessage = null;
      _safeNotify();
    } catch (_) {
      if (_isDisposed || token != _loadToken) return;
      _isPlaying = false;
      _isBuffering = false;
      _errorMessage =
          'Impossible de lire ce flux audio. Vérifiez votre connexion.';
      await _disposeController();
      _safeNotify();
    }
  }

  Future<void> togglePlayPause() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      if (_currentTrack != null) {
        await playTrack(_currentTrack!, fromQueue: _queue);
      } else if (_queue.isNotEmpty) {
        await playTrack(_queue.first, fromQueue: _queue);
      }
      return;
    }

    if (controller.value.isPlaying) {
      await controller.pause();
      _isPlaying = false;
    } else {
      final value = controller.value;
      if (value.duration > Duration.zero &&
          value.position >= value.duration - const Duration(milliseconds: 300)) {
        await controller.seekTo(Duration.zero);
      }
      await controller.play();
      _isPlaying = true;
    }
    _safeNotify();
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    final currentIdx = currentIndex;
    int nextIdx;
    if (_isShuffle && _queue.length > 1) {
      do {
        nextIdx = _random.nextInt(_queue.length);
      } while (nextIdx == currentIdx);
    } else if (currentIdx < 0) {
      nextIdx = 0;
    } else {
      nextIdx = (currentIdx + 1) % _queue.length;
    }

    await playTrack(_queue[nextIdx], fromQueue: _queue);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    if (_position.inSeconds > 3 &&
        _controller != null &&
        _controller!.value.isInitialized) {
      await seekTo(Duration.zero);
      return;
    }

    final currentIdx = currentIndex;
    int prevIdx;
    if (_isShuffle && _queue.length > 1) {
      do {
        prevIdx = _random.nextInt(_queue.length);
      } while (prevIdx == currentIdx);
    } else if (currentIdx <= 0) {
      prevIdx = _queue.length - 1;
    } else {
      prevIdx = currentIdx - 1;
    }

    await playTrack(_queue[prevIdx], fromQueue: _queue);
  }

  Future<void> seekTo(Duration pos) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final maxDuration = controller.value.duration;
    Duration target = pos;
    if (target < Duration.zero) {
      target = Duration.zero;
    } else if (maxDuration > Duration.zero && target > maxDuration) {
      target = maxDuration;
    }

    _position = target;
    _safeNotify();
    await controller.seekTo(target);
  }

  void toggleRepeat() {
    _isRepeat = !_isRepeat;
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      unawaited(controller.setLooping(_isRepeat));
    }
    _safeNotify();
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    _safeNotify();
  }

  Future<void> setSpeed(double s) async {
    final clamped = s.clamp(0.5, 2.0).toDouble();
    _speed = clamped;
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      try {
        await controller.setPlaybackSpeed(clamped);
      } catch (_) {
        // Ignore if platform temporarily rejects speed change.
      }
    }
    _safeNotify();
  }

  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTargetTime = null;

    if (minutes == null || minutes <= 0) {
      _sleepTimerMinutes = null;
      _safeNotify();
      return;
    }

    _sleepTimerMinutes = minutes;
    _sleepTargetTime = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      _sleepTimer = null;
      _sleepTimerMinutes = null;
      _sleepTargetTime = null;
      if (_controller != null &&
          _controller!.value.isInitialized &&
          _controller!.value.isPlaying) {
        unawaited(_controller!.pause());
      }
      _isPlaying = false;
      _safeNotify();
    });
    _safeNotify();
  }

  Future<void> stop() async {
    _loadToken++;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerMinutes = null;
    _sleepTargetTime = null;
    _isHandlingCompletion = false;

    await _disposeController();

    _currentTrack = null;
    _isPlaying = false;
    _isBuffering = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _errorMessage = null;
    _safeNotify();
  }

  void _onControllerUpdate() {
    final controller = _controller;
    if (_isDisposed || controller == null) return;

    final value = controller.value;
    if (value.hasError) {
      _isPlaying = false;
      _isBuffering = false;
      _errorMessage = 'Erreur de lecture du flux audio.';
      _safeNotify();
      return;
    }

    final nextPlaying = value.isPlaying;
    final nextBuffering = value.isBuffering;
    final nextPosition = value.position;
    final nextDuration = value.duration;

    final stateChanged = nextPlaying != _isPlaying ||
        nextBuffering != _isBuffering ||
        nextDuration != _duration;

    _isPlaying = nextPlaying;
    _isBuffering = nextBuffering;
    _position = nextPosition;
    _duration = nextDuration;

    final hasEnded = value.isInitialized &&
        !value.isPlaying &&
        nextDuration > Duration.zero &&
        nextPosition >= nextDuration - const Duration(milliseconds: 350);

    if (hasEnded && !_isRepeat && !_isHandlingCompletion) {
      _isHandlingCompletion = true;
      unawaited(next());
      return;
    }

    final now = DateTime.now();
    if (stateChanged ||
        now.difference(_lastProgressNotify).inMilliseconds >= 250) {
      _lastProgressNotify = now;
      _safeNotify();
    }
  }

  Future<void> _disposeController() async {
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    controller.removeListener(_onControllerUpdate);
    try {
      await controller.dispose();
    } catch (_) {
      // Ignore disposal errors from uninitialized controllers.
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      controller.removeListener(_onControllerUpdate);
      unawaited(controller.dispose());
    }
    super.dispose();
  }
}

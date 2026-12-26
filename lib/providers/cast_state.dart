import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/cast_device.dart';

class CastState extends ChangeNotifier {
  static const String _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final Random _random = Random();
  final List<CastDevice> _devices = List<CastDevice>.from(CastDevice.sampleDevices);

  bool _isScanning = false;
  String? _activeDeviceId;
  bool _isMirroring = false;
  bool _remotePlaying = false;
  double _remoteVolume = 0.75;
  String _syncRoomCode = 'WF-4829';
  String? _currentMediaTitle;

  CastState() {
    _syncRoomCode = _generateSyncCode();
  }

  List<CastDevice> get devices => List.unmodifiable(_devices);

  bool get isScanning => _isScanning;

  List<CastDevice> get connectedDevices =>
      List.unmodifiable(_devices.where((d) => d.isConnected));

  CastDevice? get activeDevice {
    if (_activeDeviceId != null) {
      for (final device in _devices) {
        if (device.id == _activeDeviceId && device.isConnected) {
          return device;
        }
      }
    }
    for (final device in _devices) {
      if (device.isConnected) return device;
    }
    return null;
  }

  bool get isMirroring => _isMirroring;

  bool get remotePlaying => _remotePlaying;

  double get remoteVolume => _remoteVolume;

  String get syncRoomCode => _syncRoomCode;

  String? get currentMediaTitle => _currentMediaTitle;

  Future<void> scanDevices() async {
    if (_isScanning) return;
    _isScanning = true;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 900));

    final existingById = {for (final d in _devices) d.id: d};
    final refreshed = <CastDevice>[];
    for (final sample in CastDevice.sampleDevices) {
      refreshed.add(existingById.remove(sample.id) ?? sample);
    }
    refreshed.addAll(existingById.values);

    _devices
      ..clear()
      ..addAll(refreshed);
    _isScanning = false;
    notifyListeners();
  }

  void connectDevice(CastDevice device) {
    final index = _devices.indexWhere((d) => d.id == device.id);
    final updated = device.copyWith(
      isConnected: true,
      isMirroring: _isMirroring,
    );
    if (index >= 0) {
      _devices[index] = updated;
    } else {
      _devices.add(updated);
    }
    _activeDeviceId = updated.id;
    notifyListeners();
  }

  void disconnectDevice(String id) {
    final index = _devices.indexWhere((d) => d.id == id);
    if (index < 0) return;

    _devices[index] = _devices[index].copyWith(
      isConnected: false,
      isMirroring: false,
    );

    if (_activeDeviceId == id) {
      _activeDeviceId = null;
      for (final d in _devices) {
        if (d.isConnected) {
          _activeDeviceId = d.id;
          break;
        }
      }
    }

    if (connectedDevices.isEmpty) {
      _isMirroring = false;
      _remotePlaying = false;
    }
    notifyListeners();
  }

  void disconnectAll() {
    for (var i = 0; i < _devices.length; i++) {
      if (_devices[i].isConnected || _devices[i].isMirroring) {
        _devices[i] = _devices[i].copyWith(
          isConnected: false,
          isMirroring: false,
        );
      }
    }
    _activeDeviceId = null;
    _isMirroring = false;
    _remotePlaying = false;
    notifyListeners();
  }

  void toggleMirroring() {
    _isMirroring = !_isMirroring;
    for (var i = 0; i < _devices.length; i++) {
      if (_devices[i].isConnected) {
        _devices[i] = _devices[i].copyWith(isMirroring: _isMirroring);
      }
    }
    notifyListeners();
  }

  void setRemotePlaying(bool playing) {
    if (_remotePlaying == playing) return;
    _remotePlaying = playing;
    notifyListeners();
  }

  void setRemoteVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0).toDouble();
    if (_remoteVolume == clamped) return;
    _remoteVolume = clamped;
    notifyListeners();
  }

  void setCurrentMediaTitle(String? title) {
    if (_currentMediaTitle == title) return;
    _currentMediaTitle = title;
    notifyListeners();
  }

  void regenerateSyncCode() {
    _syncRoomCode = _generateSyncCode();
    notifyListeners();
  }

  String _generateSyncCode() {
    final buffer = StringBuffer('WF-');
    for (var i = 0; i < 4; i++) {
      buffer.write(_codeAlphabet[_random.nextInt(_codeAlphabet.length)]);
    }
    return buffer.toString();
  }
}

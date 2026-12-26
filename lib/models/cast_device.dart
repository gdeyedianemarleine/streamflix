enum CastDeviceType {
  chromecast,
  smartTv,
  airPlay,
  browser,
  tablet,
  miracast;

  String get labelFr {
    switch (this) {
      case CastDeviceType.chromecast:
        return 'Chromecast';
      case CastDeviceType.smartTv:
        return 'Smart TV';
      case CastDeviceType.airPlay:
        return 'AirPlay';
      case CastDeviceType.browser:
        return 'Navigateur Web';
      case CastDeviceType.tablet:
        return 'Tablette';
      case CastDeviceType.miracast:
        return 'Miracast';
    }
  }
}

class CastDevice {
  final String id;
  final String name;
  final String room;
  final CastDeviceType type;
  final String resolution;
  final bool isConnected;
  final bool isMirroring;

  const CastDevice({
    required this.id,
    required this.name,
    required this.room,
    required this.type,
    required this.resolution,
    this.isConnected = false,
    this.isMirroring = false,
  });

  CastDevice copyWith({
    String? id,
    String? name,
    String? room,
    CastDeviceType? type,
    String? resolution,
    bool? isConnected,
    bool? isMirroring,
  }) {
    return CastDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      room: room ?? this.room,
      type: type ?? this.type,
      resolution: resolution ?? this.resolution,
      isConnected: isConnected ?? this.isConnected,
      isMirroring: isMirroring ?? this.isMirroring,
    );
  }

  static const List<CastDevice> sampleDevices = [
    CastDevice(
      id: 'smart-tv-salon',
      name: 'Smart TV Salon',
      room: 'Salon',
      type: CastDeviceType.smartTv,
      resolution: '4K HDR',
    ),
    CastDevice(
      id: 'chromecast-chambre',
      name: 'Chromecast Chambre',
      room: 'Chambre',
      type: CastDeviceType.chromecast,
      resolution: '1080p HD',
    ),
    CastDevice(
      id: 'ecran-web-pc',
      name: 'Écran Web PC',
      room: 'Bureau',
      type: CastDeviceType.browser,
      resolution: '1440p',
    ),
    CastDevice(
      id: 'tablette-cuisine',
      name: 'Tablette Cuisine',
      room: 'Cuisine',
      type: CastDeviceType.tablet,
      resolution: '1080p',
    ),
  ];
}

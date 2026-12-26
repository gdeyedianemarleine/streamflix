class SubscriptionPlan {
  final String id;
  final String name;
  final String monthlyPriceLabel;
  final String annualPriceLabel;
  final double monthlyPrice;
  final double annualPrice;
  final String resolution;
  final String qualityBadge;
  final int maxScreens;
  final bool hasAds;
  final bool hasDownloads;
  final int maxDownloadDevices;
  final bool hasSpatialAudio;
  final String highlightLabel;
  final List<String> features;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.monthlyPriceLabel,
    required this.annualPriceLabel,
    required this.monthlyPrice,
    required this.annualPrice,
    required this.resolution,
    required this.qualityBadge,
    required this.maxScreens,
    required this.hasAds,
    required this.hasDownloads,
    required this.maxDownloadDevices,
    required this.hasSpatialAudio,
    required this.highlightLabel,
    required this.features,
  });

  /// Alias pratique pour compatibilité.
  int get screens => maxScreens;

  /// Alias pratique pour compatibilité.
  bool get downloads => hasDownloads;

  String priceLabel({required bool annual}) =>
      annual ? annualPriceLabel : monthlyPriceLabel;

  String formattedAmount({required bool annual}) {
    final value = (annual ? annualPrice : monthlyPrice).round();
    return '${_formatFcfa(value)} FCFA';
  }

  static String _formatFcfa(int amount) {
    final raw = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final remaining = raw.length - i;
      buffer.write(raw[i]);
      if (remaining > 1 && (remaining - 1) % 3 == 0) {
        buffer.write(' ');
      }
    }
    return buffer.toString();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'monthlyPriceLabel': monthlyPriceLabel,
      'annualPriceLabel': annualPriceLabel,
      'monthlyPrice': monthlyPrice,
      'annualPrice': annualPrice,
      'resolution': resolution,
      'qualityBadge': qualityBadge,
      'maxScreens': maxScreens,
      'hasAds': hasAds,
      'hasDownloads': hasDownloads,
      'maxDownloadDevices': maxDownloadDevices,
      'hasSpatialAudio': hasSpatialAudio,
      'highlightLabel': highlightLabel,
      'features': features,
    };
  }

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? SubscriptionPlans.essentiel.id;
    return SubscriptionPlans.byId(id);
  }
}

class SubscriptionPlans {
  SubscriptionPlans._();

  static const SubscriptionPlan essentiel = SubscriptionPlan(
    id: 'essentiel',
    name: 'WaveFlix Illimité',
    monthlyPriceLabel: '500 FCFA/mois',
    annualPriceLabel: '5 000 FCFA/an',
    monthlyPrice: 500,
    annualPrice: 5000,
    resolution: 'HD 1080p',
    qualityBadge: 'HD 1080p',
    maxScreens: 2,
    hasAds: false,
    hasDownloads: true,
    maxDownloadDevices: 99,
    hasSpatialAudio: false,
    highlightLabel: 'Offre vedette',
    features: [
      'Qualité HD 1080p fluide',
      '2 écrans simultanés',
      'Sans aucune publicité',
      'Téléchargements illimités hors-ligne',
    ],
  );

  static const SubscriptionPlan famille = SubscriptionPlan(
    id: 'famille',
    name: 'Pass Famille',
    monthlyPriceLabel: '1 000 FCFA/mois',
    annualPriceLabel: '10 000 FCFA/an',
    monthlyPrice: 1000,
    annualPrice: 10000,
    resolution: 'Full HD / 4K',
    qualityBadge: 'Full HD / 4K',
    maxScreens: 4,
    hasAds: false,
    hasDownloads: true,
    maxDownloadDevices: 99,
    hasSpatialAudio: false,
    highlightLabel: 'Populaire',
    features: [
      'Qualité Full HD / 4K',
      '4 écrans simultanés',
      'Profils Enfants & verrouillage PIN',
      'Sans publicité + téléchargements illimités',
    ],
  );

  static const SubscriptionPlan premium = SubscriptionPlan(
    id: 'premium',
    name: 'Ultra 4K',
    monthlyPriceLabel: '1 500 FCFA/mois',
    annualPriceLabel: '15 000 FCFA/an',
    monthlyPrice: 1500,
    annualPrice: 15000,
    resolution: '4K Ultra HD + HDR',
    qualityBadge: '4K HDR',
    maxScreens: 6,
    hasAds: false,
    hasDownloads: true,
    maxDownloadDevices: 99,
    hasSpatialAudio: true,
    highlightLabel: 'Meilleure expérience',
    features: [
      'Qualité 4K Ultra HD + HDR',
      '6 écrans simultanés',
      'Audio spatial & support prioritaire',
      'Sans publicité + téléchargements illimités',
    ],
  );

  /// Alias de compatibilité ascendante pour les écrans existants.
  static const SubscriptionPlan essentielPub = essentiel;

  /// Alias de compatibilité ascendante pour les écrans existants.
  static const SubscriptionPlan standard = essentiel;

  static const List<SubscriptionPlan> all = [
    essentiel,
    famille,
    premium,
  ];

  static SubscriptionPlan byId(String id) {
    switch (id) {
      case 'essentiel':
      case 'essentiel_pub':
      case 'standard':
        return essentiel;
      case 'famille':
        return famille;
      case 'premium':
        return premium;
      default:
        return essentiel;
    }
  }
}

class BillingInvoice {
  final String id;
  final String dateLabel;
  final String planName;
  final String amount;
  final String status;

  const BillingInvoice({
    required this.id,
    required this.dateLabel,
    required this.planName,
    required this.amount,
    required this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'dateLabel': dateLabel,
      'planName': planName,
      'amount': amount,
      'status': status,
    };
  }

  factory BillingInvoice.fromJson(Map<String, dynamic> json) {
    return BillingInvoice(
      id: json['id'] as String? ?? 'INV-000',
      dateLabel: json['dateLabel'] as String? ?? '',
      planName: json['planName'] as String? ?? 'WaveFlix Illimité',
      amount: json['amount'] as String? ?? '500 FCFA',
      status: json['status'] as String? ?? 'Payé',
    );
  }
}

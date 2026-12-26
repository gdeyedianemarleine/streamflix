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

  String priceLabel({required bool annual}) =>
      annual ? annualPriceLabel : monthlyPriceLabel;

  String formattedAmount({required bool annual}) {
    final value = annual ? annualPrice : monthlyPrice;
    return '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
  }
}

class SubscriptionPlans {
  SubscriptionPlans._();

  static const SubscriptionPlan essentielPub = SubscriptionPlan(
    id: 'essentiel_pub',
    name: 'Standard avec pub',
    monthlyPriceLabel: '5,99 €/mois',
    annualPriceLabel: '59,90 €/an',
    monthlyPrice: 5.99,
    annualPrice: 59.90,
    resolution: '1080p Full HD',
    qualityBadge: 'Full HD',
    maxScreens: 2,
    hasAds: true,
    hasDownloads: false,
    maxDownloadDevices: 0,
    hasSpatialAudio: false,
    highlightLabel: 'Économique',
    features: [
      'Qualité vidéo 1080p Full HD',
      '2 écrans simultanés',
      'Publicité limitée avant et pendant',
      'Catalogue quasi complet WaveFlix',
    ],
  );

  static const SubscriptionPlan standard = SubscriptionPlan(
    id: 'standard',
    name: 'Standard',
    monthlyPriceLabel: '13,49 €/mois',
    annualPriceLabel: '134,90 €/an',
    monthlyPrice: 13.49,
    annualPrice: 134.90,
    resolution: '1080p Full HD',
    qualityBadge: 'Full HD',
    maxScreens: 2,
    hasAds: false,
    hasDownloads: true,
    maxDownloadDevices: 2,
    hasSpatialAudio: false,
    highlightLabel: 'Populaire',
    features: [
      'Qualité vidéo 1080p Full HD',
      '2 écrans simultanés',
      'Sans aucune publicité',
      'Téléchargements sur 2 appareils',
    ],
  );

  static const SubscriptionPlan premium = SubscriptionPlan(
    id: 'premium',
    name: 'Premium',
    monthlyPriceLabel: '19,99 €/mois',
    annualPriceLabel: '199,90 €/an',
    monthlyPrice: 19.99,
    annualPrice: 199.90,
    resolution: '4K Ultra HD + HDR',
    qualityBadge: '4K HDR',
    maxScreens: 4,
    hasAds: false,
    hasDownloads: true,
    maxDownloadDevices: 6,
    hasSpatialAudio: true,
    highlightLabel: 'Meilleure expérience',
    features: [
      'Qualité vidéo 4K Ultra HD + HDR',
      '4 écrans simultanés',
      'Sans publicité + Audio spatial',
      'Téléchargements sur 6 appareils',
    ],
  );

  static const List<SubscriptionPlan> all = [
    essentielPub,
    standard,
    premium,
  ];

  static SubscriptionPlan byId(String id) {
    for (final plan in all) {
      if (plan.id == id) return plan;
    }
    return standard;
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
      planName: json['planName'] as String? ?? 'Standard',
      amount: json['amount'] as String? ?? '13,49 €',
      status: json['status'] as String? ?? 'Payé',
    );
  }
}

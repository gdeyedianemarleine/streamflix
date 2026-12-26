enum RentalType {
  rental,
  purchase;

  String get labelFr {
    switch (this) {
      case RentalType.rental:
        return 'Location 48h';
      case RentalType.purchase:
        return 'Achat permanent';
    }
  }

  int get defaultPriceXof {
    switch (this) {
      case RentalType.rental:
        return 300;
      case RentalType.purchase:
        return 1500;
    }
  }
}

class RentalItem {
  final String mediaId;
  final String title;
  final String posterUrl;
  final RentalType type;
  final int amountXof;
  final String paymentMethod;
  final DateTime purchasedAt;
  final DateTime? expiresAt;
  final String? orderReference;
  final bool serverVerified;

  const RentalItem({
    required this.mediaId,
    required this.title,
    required this.posterUrl,
    required this.type,
    required this.amountXof,
    required this.paymentMethod,
    required this.purchasedAt,
    this.expiresAt,
    this.orderReference,
    this.serverVerified = false,
  });

  bool get isExpired {
    if (type == RentalType.purchase) return false;
    final expiry = expiresAt ?? purchasedAt.add(const Duration(hours: 48));
    return DateTime.now().isAfter(expiry);
  }

  String get remainingLabel {
    if (type == RentalType.purchase) {
      return 'Accès permanent';
    }
    final expiry = expiresAt ?? purchasedAt.add(const Duration(hours: 48));
    final diff = expiry.difference(DateTime.now());
    if (diff.isNegative || diff.inSeconds <= 0) {
      return 'Expirée';
    }
    if (diff.inHours >= 1) {
      return '${diff.inHours}h restantes';
    }
    if (diff.inMinutes >= 1) {
      return '${diff.inMinutes} min restantes';
    }
    return '< 1 min restante';
  }

  String get formattedAmount => formatXof(amountXof);

  static String formatXof(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(' ');
      }
    }
    return '${buffer.toString()} FCFA';
  }

  RentalItem copyWith({
    String? mediaId,
    String? title,
    String? posterUrl,
    RentalType? type,
    int? amountXof,
    String? paymentMethod,
    DateTime? purchasedAt,
    DateTime? expiresAt,
    String? orderReference,
    bool? serverVerified,
  }) {
    return RentalItem(
      mediaId: mediaId ?? this.mediaId,
      title: title ?? this.title,
      posterUrl: posterUrl ?? this.posterUrl,
      type: type ?? this.type,
      amountXof: amountXof ?? this.amountXof,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      purchasedAt: purchasedAt ?? this.purchasedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      orderReference: orderReference ?? this.orderReference,
      serverVerified: serverVerified ?? this.serverVerified,
    );
  }

  Map<String, dynamic> toJson() => {
        'mediaId': mediaId,
        'title': title,
        'posterUrl': posterUrl,
        'type': type.name,
        'amountXof': amountXof,
        'paymentMethod': paymentMethod,
        'purchasedAt': purchasedAt.toIso8601String(),
        'expiresAt': expiresAt?.toIso8601String(),
        'orderReference': orderReference,
        'serverVerified': serverVerified,
      };

  factory RentalItem.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? '').toString();
    final parsedType = RentalType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => RentalType.rental,
    );

    final rawAmount = json['amountXof'];
    final parsedAmount = rawAmount is num
        ? rawAmount.toInt()
        : (int.tryParse(rawAmount?.toString() ?? '') ??
            parsedType.defaultPriceXof);

    final purchasedAt =
        DateTime.tryParse((json['purchasedAt'] ?? '').toString()) ??
            DateTime.now();

    final rawExpires = json['expiresAt'];
    final DateTime? expiresAt = rawExpires != null && rawExpires.toString().isNotEmpty
        ? DateTime.tryParse(rawExpires.toString())
        : (parsedType == RentalType.rental
            ? purchasedAt.add(const Duration(hours: 48))
            : null);

    return RentalItem(
      mediaId: (json['mediaId'] ?? '').toString(),
      title: (json['title'] ?? 'Sans titre').toString(),
      posterUrl: (json['posterUrl'] ?? '').toString(),
      type: parsedType,
      amountXof: parsedAmount,
      paymentMethod: (json['paymentMethod'] ?? 'GeniusPay').toString(),
      purchasedAt: purchasedAt,
      expiresAt: expiresAt,
      orderReference: json['orderReference']?.toString(),
      serverVerified: json['serverVerified'] == true,
    );
  }
}

import 'package:flutter/material.dart';

class UserProfile {
  final String id;
  final String name;
  final int avatarColorValue;
  final int avatarIconCode;
  final bool isKids;
  final String maturityRating;
  final String? pinCode;
  final String preferredLanguage;
  final bool autoplayNext;
  final bool autoplayPreviews;

  const UserProfile({
    required this.id,
    required this.name,
    required this.avatarColorValue,
    required this.avatarIconCode,
    this.isKids = false,
    this.maturityRating = '18+',
    this.pinCode,
    this.preferredLanguage = 'Français',
    this.autoplayNext = true,
    this.autoplayPreviews = true,
  });

  Color get avatarColor => Color(avatarColorValue);

  IconData get avatarIcon => iconFromCode(avatarIconCode);

  bool get hasPin => pinCode != null && pinCode!.length == 4;

  static const List<int> availableColorValues = [
    0xFFE50914, // WaveFlix Red
    0xFF2563EB, // Royal Blue
    0xFF8B5CF6, // Accent Purple
    0xFF10B981, // Emerald
    0xFFF59E0B, // Amber
    0xFFEC4899, // Pink
    0xFF06B6D4, // Cyan
    0xFF6366F1, // Indigo
  ];

  static const List<IconData> availableIcons = [
    Icons.person_rounded,
    Icons.face_rounded,
    Icons.movie_filter_rounded,
    Icons.child_care_rounded,
    Icons.auto_awesome_rounded,
    Icons.sports_esports_rounded,
    Icons.headphones_rounded,
    Icons.pets_rounded,
  ];

  static const List<String> maturityRatings = [
    'Tous',
    '7+',
    '12+',
    '16+',
    '18+',
  ];

  static const List<String> languages = [
    'Français',
    'English',
    'Español',
    'Deutsch',
    'Italiano',
  ];

  /// Maps a stored codePoint back to a const [IconData] for icon tree-shaking.
  static IconData iconFromCode(int codePoint) {
    for (final icon in availableIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.person_rounded;
  }

  UserProfile copyWith({
    String? id,
    String? name,
    int? avatarColorValue,
    int? avatarIconCode,
    bool? isKids,
    String? maturityRating,
    String? pinCode,
    bool clearPin = false,
    String? preferredLanguage,
    bool? autoplayNext,
    bool? autoplayPreviews,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      avatarIconCode: avatarIconCode ?? this.avatarIconCode,
      isKids: isKids ?? this.isKids,
      maturityRating: maturityRating ?? this.maturityRating,
      pinCode: clearPin ? null : (pinCode ?? this.pinCode),
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      autoplayNext: autoplayNext ?? this.autoplayNext,
      autoplayPreviews: autoplayPreviews ?? this.autoplayPreviews,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatarColorValue': avatarColorValue,
      'avatarIconCode': avatarIconCode,
      'isKids': isKids,
      'maturityRating': maturityRating,
      'pinCode': pinCode,
      'preferredLanguage': preferredLanguage,
      'autoplayNext': autoplayNext,
      'autoplayPreviews': autoplayPreviews,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? 'profile_1',
      name: json['name'] as String? ?? 'Profil',
      avatarColorValue: json['avatarColorValue'] as int? ?? 0xFFE50914,
      avatarIconCode:
          json['avatarIconCode'] as int? ?? Icons.person_rounded.codePoint,
      isKids: json['isKids'] as bool? ?? false,
      maturityRating: json['maturityRating'] as String? ?? '18+',
      pinCode: json['pinCode'] as String?,
      preferredLanguage: json['preferredLanguage'] as String? ?? 'Français',
      autoplayNext: json['autoplayNext'] as bool? ?? true,
      autoplayPreviews: json['autoplayPreviews'] as bool? ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is UserProfile && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

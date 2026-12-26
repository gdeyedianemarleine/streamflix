import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/subscription_plan.dart';
import '../models/user_profile.dart';

class AccountService {
  static const _kIsSignedIn = 'wf_is_signed_in';
  static const _kUserEmail = 'wf_user_email';
  static const _kProfiles = 'wf_profiles';
  static const _kActiveProfileId = 'wf_active_profile_id';
  static const _kCurrentPlanId = 'wf_current_plan_id';
  static const _kIsAnnualBilling = 'wf_is_annual_billing';
  static const _kSubscriptionStatus = 'wf_subscription_status';
  static const _kPaymentLast4 = 'wf_payment_last4';
  static const _kBillingHistory = 'wf_billing_history';
  static const _kReminders = 'wf_reminders';
  static const _kRatings = 'wf_ratings';
  static const _kReadNotifIds = 'wf_read_notif_ids';
  static const _kVideoQuality = 'wf_video_quality';
  static const _kDownloadQuality = 'wf_download_quality';
  static const _kWifiOnly = 'wf_wifi_only_downloads';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<bool> loadIsSignedIn() async =>
      (await _instance).getBool(_kIsSignedIn) ?? false;

  Future<void> saveIsSignedIn(bool value) async =>
      (await _instance).setBool(_kIsSignedIn, value);

  Future<String?> loadUserEmail() async =>
      (await _instance).getString(_kUserEmail);

  Future<void> saveUserEmail(String? email) async {
    final prefs = await _instance;
    if (email == null || email.isEmpty) {
      await prefs.remove(_kUserEmail);
    } else {
      await prefs.setString(_kUserEmail, email);
    }
  }

  Future<List<UserProfile>> loadProfiles() async {
    final raw = (await _instance).getString(_kProfiles);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(UserProfile.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveProfiles(List<UserProfile> profiles) async {
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await (await _instance).setString(_kProfiles, encoded);
  }

  Future<String?> loadActiveProfileId() async =>
      (await _instance).getString(_kActiveProfileId);

  Future<void> saveActiveProfileId(String id) async =>
      (await _instance).setString(_kActiveProfileId, id);

  Future<String> loadCurrentPlanId() async =>
      (await _instance).getString(_kCurrentPlanId) ?? 'standard';

  Future<void> saveCurrentPlanId(String planId) async =>
      (await _instance).setString(_kCurrentPlanId, planId);

  Future<bool> loadIsAnnualBilling() async =>
      (await _instance).getBool(_kIsAnnualBilling) ?? false;

  Future<void> saveIsAnnualBilling(bool annual) async =>
      (await _instance).setBool(_kIsAnnualBilling, annual);

  Future<String> loadSubscriptionStatus() async =>
      (await _instance).getString(_kSubscriptionStatus) ?? 'Actif';

  Future<void> saveSubscriptionStatus(String status) async =>
      (await _instance).setString(_kSubscriptionStatus, status);

  Future<String> loadPaymentLast4() async =>
      (await _instance).getString(_kPaymentLast4) ?? '4242';

  Future<void> savePaymentLast4(String last4) async =>
      (await _instance).setString(_kPaymentLast4, last4);

  Future<List<BillingInvoice>> loadBillingHistory() async {
    final raw = (await _instance).getString(_kBillingHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(BillingInvoice.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveBillingHistory(List<BillingInvoice> invoices) async {
    final encoded = jsonEncode(invoices.map((i) => i.toJson()).toList());
    await (await _instance).setString(_kBillingHistory, encoded);
  }

  Future<Set<String>> loadReminders() async {
    final list = (await _instance).getStringList(_kReminders);
    return list?.toSet() ?? <String>{};
  }

  Future<void> saveReminders(Set<String> mediaIds) async =>
      (await _instance).setStringList(_kReminders, mediaIds.toList());

  Future<Map<String, int>> loadRatings() async {
    final raw = (await _instance).getString(_kRatings);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, value is int ? value : 0),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveRatings(Map<String, int> ratings) async =>
      (await _instance).setString(_kRatings, jsonEncode(ratings));

  Future<Set<String>> loadReadNotificationIds() async {
    final list = (await _instance).getStringList(_kReadNotifIds);
    return list?.toSet() ?? <String>{};
  }

  Future<void> saveReadNotificationIds(Set<String> ids) async =>
      (await _instance).setStringList(_kReadNotifIds, ids.toList());

  Future<String> loadVideoQuality() async =>
      (await _instance).getString(_kVideoQuality) ?? 'Auto';

  Future<void> saveVideoQuality(String quality) async =>
      (await _instance).setString(_kVideoQuality, quality);

  Future<String> loadDownloadQuality() async =>
      (await _instance).getString(_kDownloadQuality) ?? 'Standard';

  Future<void> saveDownloadQuality(String quality) async =>
      (await _instance).setString(_kDownloadQuality, quality);

  Future<bool> loadWifiOnlyDownloads() async =>
      (await _instance).getBool(_kWifiOnly) ?? true;

  Future<void> saveWifiOnlyDownloads(bool wifiOnly) async =>
      (await _instance).setBool(_kWifiOnly, wifiOnly);
}

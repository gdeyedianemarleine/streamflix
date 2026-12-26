import 'package:flutter/material.dart';
import '../models/notification_item.dart';
import '../models/subscription_plan.dart';
import '../models/user_profile.dart';
import '../services/account_service.dart';

class AccountState extends ChangeNotifier {
  final AccountService _service;

  AccountState({AccountService? service})
      : _service = service ?? AccountService();

  bool _initialized = false;
  bool get initialized => _initialized;

  // Auth
  bool _isSignedIn = false;
  bool get isSignedIn => _isSignedIn;

  String _userEmail = '';
  String get userEmail => _userEmail;

  // Profiles
  List<UserProfile> _profiles = [];
  List<UserProfile> get profiles => List.unmodifiable(_profiles);

  String _activeProfileId = '';
  UserProfile get activeProfile {
    if (_profiles.isEmpty) {
      return _defaultProfiles().first;
    }
    return _profiles.firstWhere(
      (p) => p.id == _activeProfileId,
      orElse: () => _profiles.first,
    );
  }

  // Subscription
  String _currentPlanId = 'standard';
  SubscriptionPlan get currentPlan => SubscriptionPlans.byId(_currentPlanId);

  bool _isAnnualBilling = false;
  bool get isAnnualBilling => _isAnnualBilling;

  String _paymentMethodLast4 = '4242';
  String get paymentMethodLast4 => _paymentMethodLast4;

  String _subscriptionStatus = 'Actif';
  String get subscriptionStatus => _subscriptionStatus;

  List<BillingInvoice> _billingHistory = [];
  List<BillingInvoice> get billingHistory => List.unmodifiable(_billingHistory);

  // Preferences
  String _videoQuality = 'Auto';
  String get videoQuality => _videoQuality;

  String _downloadQuality = 'Standard';
  String get downloadQuality => _downloadQuality;

  bool _wifiOnlyDownloads = true;
  bool get wifiOnlyDownloads => _wifiOnlyDownloads;

  // Social / Alerts
  Set<String> _reminders = {};
  Set<String> get reminders => Set.unmodifiable(_reminders);

  Map<String, int> _ratings = {};
  Map<String, int> get ratings => Map.unmodifiable(_ratings);

  // Notifications
  List<NotificationItem> _notifications = [];
  Set<String> _readNotificationIds = {};
  List<NotificationItem> get notifications => List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> init() async {
    if (_initialized) return;

    _isSignedIn = await _service.loadIsSignedIn();
    _userEmail = await _service.loadUserEmail() ?? '';
    _profiles = await _service.loadProfiles();
    if (_profiles.isEmpty) {
      _profiles = _defaultProfiles();
      await _service.saveProfiles(_profiles);
    }

    final savedProfileId = await _service.loadActiveProfileId();
    if (savedProfileId != null &&
        _profiles.any((p) => p.id == savedProfileId)) {
      _activeProfileId = savedProfileId;
    } else {
      _activeProfileId = _profiles.first.id;
      await _service.saveActiveProfileId(_activeProfileId);
    }

    _currentPlanId = await _service.loadCurrentPlanId();
    _isAnnualBilling = await _service.loadIsAnnualBilling();
    _subscriptionStatus = await _service.loadSubscriptionStatus();
    _paymentMethodLast4 = await _service.loadPaymentLast4();

    _billingHistory = await _service.loadBillingHistory();
    if (_billingHistory.isEmpty) {
      _billingHistory = _defaultBillingHistory();
      await _service.saveBillingHistory(_billingHistory);
    }

    _reminders = await _service.loadReminders();
    _ratings = await _service.loadRatings();
    _readNotificationIds = await _service.loadReadNotificationIds();
    _videoQuality = await _service.loadVideoQuality();
    _downloadQuality = await _service.loadDownloadQuality();
    _wifiOnlyDownloads = await _service.loadWifiOnlyDownloads();

    _notifications = _defaultNotifications()
        .map((n) => n.copyWith(isRead: _readNotificationIds.contains(n.id)))
        .toList();

    _initialized = true;
    notifyListeners();
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<bool> signIn(String email, String password) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || password.isEmpty) return false;
    _isSignedIn = true;
    _userEmail = trimmed;
    await _service.saveIsSignedIn(true);
    await _service.saveUserEmail(_userEmail);
    notifyListeners();
    return true;
  }

  Future<bool> signUp(String email, String password, String planId) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || password.length < 6) return false;

    final plan = SubscriptionPlans.byId(planId);
    _isSignedIn = true;
    _userEmail = trimmed;
    _currentPlanId = plan.id;
    _subscriptionStatus = 'Actif';

    await _service.saveIsSignedIn(true);
    await _service.saveUserEmail(_userEmail);
    await _service.saveCurrentPlanId(_currentPlanId);
    await _service.saveSubscriptionStatus(_subscriptionStatus);

    _billingHistory = [
      BillingInvoice(
        id: 'WF-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        dateLabel: _todayLabel(),
        planName: plan.name,
        amount: plan.formattedAmount(annual: _isAnnualBilling),
        status: 'Payé',
      ),
      ..._billingHistory,
    ];
    await _service.saveBillingHistory(_billingHistory);

    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    _isSignedIn = false;
    await _service.saveIsSignedIn(false);
    notifyListeners();
  }

  // ── Profiles ──────────────────────────────────────────────────────────────

  Future<void> selectProfile(String id) async {
    if (!_profiles.any((p) => p.id == id)) return;
    _activeProfileId = id;
    await _service.saveActiveProfileId(id);
    notifyListeners();
  }

  Future<UserProfile> addProfile({
    required String name,
    required int avatarColorValue,
    required int avatarIconCode,
    bool isKids = false,
    String maturityRating = '18+',
    String? pinCode,
    String preferredLanguage = 'Français',
    bool autoplayNext = true,
    bool autoplayPreviews = true,
  }) async {
    final profile = UserProfile(
      id: 'profile_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Profil' : name.trim(),
      avatarColorValue: avatarColorValue,
      avatarIconCode: avatarIconCode,
      isKids: isKids,
      maturityRating: isKids ? '7+' : maturityRating,
      pinCode: (pinCode != null && pinCode.length == 4) ? pinCode : null,
      preferredLanguage: preferredLanguage,
      autoplayNext: autoplayNext,
      autoplayPreviews: autoplayPreviews,
    );
    _profiles = [..._profiles, profile];
    await _service.saveProfiles(_profiles);
    notifyListeners();
    return profile;
  }

  Future<void> updateProfile(UserProfile updated) async {
    final index = _profiles.indexWhere((p) => p.id == updated.id);
    if (index == -1) return;
    _profiles = [
      for (var i = 0; i < _profiles.length; i++)
        if (i == index) updated else _profiles[i],
    ];
    await _service.saveProfiles(_profiles);
    notifyListeners();
  }

  Future<bool> deleteProfile(String id) async {
    if (_profiles.length <= 1) return false;
    _profiles = _profiles.where((p) => p.id != id).toList();
    if (_activeProfileId == id) {
      _activeProfileId = _profiles.first.id;
      await _service.saveActiveProfileId(_activeProfileId);
    }
    await _service.saveProfiles(_profiles);
    notifyListeners();
    return true;
  }

  bool verifyPin(UserProfile profile, String pin) {
    if (!profile.hasPin) return true;
    return profile.pinCode == pin.trim();
  }

  // ── Subscription ──────────────────────────────────────────────────────────

  Future<void> changePlan(String planId, {bool? annual}) async {
    final plan = SubscriptionPlans.byId(planId);
    final billingAnnual = annual ?? _isAnnualBilling;
    _currentPlanId = plan.id;
    _isAnnualBilling = billingAnnual;
    _subscriptionStatus = 'Actif';

    _billingHistory = [
      BillingInvoice(
        id: 'WF-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        dateLabel: _todayLabel(),
        planName: billingAnnual ? '${plan.name} (Annuel)' : plan.name,
        amount: plan.formattedAmount(annual: billingAnnual),
        status: 'Payé',
      ),
      ..._billingHistory,
    ];

    await _service.saveCurrentPlanId(_currentPlanId);
    await _service.saveIsAnnualBilling(_isAnnualBilling);
    await _service.saveSubscriptionStatus(_subscriptionStatus);
    await _service.saveBillingHistory(_billingHistory);
    notifyListeners();
  }

  Future<void> updatePaymentMethod(String last4) async {
    final digits = last4.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 4) return;
    _paymentMethodLast4 = digits;
    await _service.savePaymentLast4(_paymentMethodLast4);
    notifyListeners();
  }

  Future<void> pauseSubscription() async {
    _subscriptionStatus = 'En pause';
    await _service.saveSubscriptionStatus(_subscriptionStatus);
    notifyListeners();
  }

  Future<void> resumeSubscription() async {
    _subscriptionStatus = 'Actif';
    await _service.saveSubscriptionStatus(_subscriptionStatus);
    notifyListeners();
  }

  Future<void> cancelSubscription() async {
    _subscriptionStatus = 'Annulé';
    await _service.saveSubscriptionStatus(_subscriptionStatus);
    notifyListeners();
  }

  // ── Preferences ───────────────────────────────────────────────────────────

  Future<void> setVideoQuality(String quality) async {
    _videoQuality = quality;
    await _service.saveVideoQuality(quality);
    notifyListeners();
  }

  Future<void> setDownloadQuality(String quality) async {
    _downloadQuality = quality;
    await _service.saveDownloadQuality(quality);
    notifyListeners();
  }

  Future<void> setWifiOnlyDownloads(bool wifiOnly) async {
    _wifiOnlyDownloads = wifiOnly;
    await _service.saveWifiOnlyDownloads(wifiOnly);
    notifyListeners();
  }

  // ── Social / Alerts ───────────────────────────────────────────────────────

  bool isReminderSet(String mediaId) => _reminders.contains(mediaId);

  Future<void> toggleReminder(String mediaId) async {
    if (_reminders.contains(mediaId)) {
      _reminders = {..._reminders}..remove(mediaId);
    } else {
      _reminders = {..._reminders, mediaId};
    }
    await _service.saveReminders(_reminders);
    notifyListeners();
  }

  /// Returns `1` (J'aime), `2` (J'adore), `-1` (Pas pour moi), or `0` (aucun).
  int getRating(String mediaId) => _ratings[mediaId] ?? 0;

  Future<void> setRating(String mediaId, int value) async {
    final next = Map<String, int>.from(_ratings);
    if (value == 0 || next[mediaId] == value) {
      next.remove(mediaId);
    } else {
      next[mediaId] = value;
    }
    _ratings = next;
    await _service.saveRatings(_ratings);
    notifyListeners();
  }

  // ── Notifications ─────────────────────────────────────────────────────────

  Future<void> markNotificationRead(String id) async {
    if (_readNotificationIds.contains(id)) return;
    _readNotificationIds = {..._readNotificationIds, id};
    _notifications = _notifications
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    await _service.saveReadNotificationIds(_readNotificationIds);
    notifyListeners();
  }

  Future<void> markAllRead() async {
    _readNotificationIds = _notifications.map((n) => n.id).toSet();
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    await _service.saveReadNotificationIds(_readNotificationIds);
    notifyListeners();
  }

  // ── Seed data ─────────────────────────────────────────────────────────────

  String _todayLabel() {
    final now = DateTime.now();
    const months = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  List<UserProfile> _defaultProfiles() {
    return [
      UserProfile(
        id: 'profile_main',
        name: 'Principal',
        avatarColorValue: 0xFFE50914,
        avatarIconCode: Icons.person_rounded.codePoint,
        isKids: false,
        maturityRating: '18+',
      ),
      UserProfile(
        id: 'profile_kids',
        name: 'Enfants',
        avatarColorValue: 0xFF10B981,
        avatarIconCode: Icons.child_care_rounded.codePoint,
        isKids: true,
        maturityRating: '7+',
        autoplayPreviews: false,
      ),
    ];
  }

  List<BillingInvoice> _defaultBillingHistory() {
    return const [
      BillingInvoice(
        id: 'WF-202612',
        dateLabel: '1 déc. 2026',
        planName: 'Standard',
        amount: '13,49 €',
        status: 'Payé',
      ),
      BillingInvoice(
        id: 'WF-202611',
        dateLabel: '1 nov. 2026',
        planName: 'Standard',
        amount: '13,49 €',
        status: 'Payé',
      ),
      BillingInvoice(
        id: 'WF-202610',
        dateLabel: '1 oct. 2026',
        planName: 'Standard avec pub',
        amount: '5,99 €',
        status: 'Payé',
      ),
    ];
  }

  List<NotificationItem> _defaultNotifications() {
    return const [
      NotificationItem(
        id: 'notif_1',
        title: 'Nouvelle saison disponible',
        subtitle: 'Les derniers épisodes viennent d’arriver en 4K HDR.',
        dateLabel: 'Aujourd’hui',
        type: 'release',
      ),
      NotificationItem(
        id: 'notif_2',
        title: 'Recommandation pour vous',
        subtitle: 'Selon vos favoris, découvrez notre sélection thriller.',
        dateLabel: 'Hier',
        type: 'recommendation',
      ),
      NotificationItem(
        id: 'notif_3',
        title: 'Nouveautés de la semaine',
        subtitle: '12 films et séries ajoutés au catalogue WaveFlix.',
        dateLabel: 'Il y a 3 jours',
        type: 'catalog',
      ),
      NotificationItem(
        id: 'notif_4',
        title: 'Facturation confirmée',
        subtitle: 'Votre abonnement WaveFlix est actif sans interruption.',
        dateLabel: 'Il y a 2 semaines',
        type: 'billing',
      ),
    ];
  }
}

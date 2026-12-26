import 'dart:convert';
import 'package:http/http.dart' as http;

/// Résultat d'une initiation de paiement GeniusPay via le backend sécurisé.
class GeniusPayCheckoutSession {
  final String reference;
  final String checkoutUrl;
  final String status;

  const GeniusPayCheckoutSession({
    required this.reference,
    required this.checkoutUrl,
    required this.status,
  });

  factory GeniusPayCheckoutSession.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;
    return GeniusPayCheckoutSession(
      reference: (data['reference'] ?? data['id'] ?? '').toString(),
      checkoutUrl: (data['payment_url'] ??
              data['checkout_url'] ??
              data['url'] ??
              '')
          .toString(),
      status: (data['status'] ?? 'pending').toString(),
    );
  }
}

/// Client GeniusPay sécurisé pour WaveFlix.
///
/// IMPORTANT : Ne JAMAIS embarquer `GENIUSPAY_API_SECRET` ni
/// `GENIUSPAY_WEBHOOK_SECRET` dans l'APK Flutter. Toutes les requêtes signées
/// vers `https://geniuspay.ci/api/v1/merchant` doivent transiter par votre
/// backend serveur configuré via `--dart-define=PAYMENTS_BACKEND_URL=...`.
class GeniusPayService {
  static const String backendBaseUrl = String.fromEnvironment(
    'PAYMENTS_BACKEND_URL',
    defaultValue: '',
  );

  final http.Client _client;

  GeniusPayService({http.Client? client}) : _client = client ?? http.Client();

  bool get isConfigured => backendBaseUrl.trim().isNotEmpty;

  /// Crée une session de paiement réelle côté serveur.
  Future<GeniusPayCheckoutSession> createCheckout({
    required String planId,
    required String planName,
    required int amountXof,
    required String customerEmail,
    required bool isAnnual,
  }) async {
    if (!isConfigured) {
      throw StateError(
        'Backend GeniusPay non configuré. Déployez le serveur sécurisé et compilez avec '
        '--dart-define=PAYMENTS_BACKEND_URL=https://votre-backend.com.',
      );
    }

    final uri = Uri.parse('$backendBaseUrl/payments/geniuspay/checkout');
    final response = await _client
        .post(
          uri,
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'plan_id': planId,
            'plan_name': planName,
            'amount': amountXof,
            'currency': 'XOF',
            'billing_cycle': isAnnual ? 'annual' : 'monthly',
            'customer_email': customerEmail,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Échec de création du paiement GeniusPay (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final session = GeniusPayCheckoutSession.fromJson(decoded);
    if (session.checkoutUrl.isEmpty) {
      throw Exception('URL de paiement GeniusPay manquante dans la réponse.');
    }
    return session;
  }

  /// Vérifie le statut réel d'une transaction côté serveur.
  Future<String> verifyPaymentStatus(String reference) async {
    if (!isConfigured) {
      throw StateError('Backend GeniusPay non configuré.');
    }

    final uri = Uri.parse(
      '$backendBaseUrl/payments/geniuspay/status/${Uri.encodeComponent(reference)}',
    );
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Impossible de vérifier le statut du paiement (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final data = (decoded['data'] is Map<String, dynamic>)
        ? decoded['data'] as Map<String, dynamic>
        : decoded;
    return (data['status'] ?? 'unknown').toString();
  }

  void dispose() {
    _client.close();
  }
}

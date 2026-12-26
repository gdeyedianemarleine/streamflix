import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme/app_theme.dart';
import '../services/geniuspay_service.dart';

/// Écran de paiement GeniusPay intégré à WaveFlix.
/// Retourne `true` via `Navigator.pop` uniquement lorsque le backend confirme
/// réellement le statut payé de la transaction.
class CheckoutScreen extends StatefulWidget {
  final GeniusPayCheckoutSession session;
  final String planName;
  final String amountLabel;

  const CheckoutScreen({
    super.key,
    required this.session,
    required this.planName,
    required this.amountLabel,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final GeniusPayService _geniusPay = GeniusPayService();
  late final WebViewController _webController;
  bool _loading = true;
  bool _verifying = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppTheme.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.session.checkoutUrl));
  }

  Future<void> _verifyStatus() async {
    setState(() {
      _verifying = true;
      _statusMessage = null;
    });
    try {
      final status = await _geniusPay.verifyPaymentStatus(widget.session.reference);
      final normalized = status.toLowerCase();
      final isPaid = normalized == 'paid' ||
          normalized == 'completed' ||
          normalized == 'success' ||
          normalized == 'succeeded';

      if (!mounted) return;
      if (isPaid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paiement confirmé pour ${widget.planName} !')),
        );
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _statusMessage = 'Statut actuel : $status. Terminez le paiement puis vérifiez à nouveau.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Vérification impossible : $e';
      });
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  void dispose() {
    _geniusPay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Paiement GeniusPay',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              '${widget.planName} • ${widget.amountLabel}',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_statusMessage != null)
            Container(
              width: double.infinity,
              color: AppTheme.surfaceElevated,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                _statusMessage!,
                style: const TextStyle(color: AppTheme.gold, fontSize: 12.5),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                WebViewWidget(controller: _webController),
                if (_loading)
                  const Center(
                    child: CircularProgressIndicator(color: AppTheme.primaryRed),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                border: Border(top: BorderSide(color: AppTheme.divider)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _verifying ? null : _verifyStatus,
                  icon: _verifying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Icon(Icons.verified_rounded),
                  label: Text(
                    _verifying
                        ? 'Vérification en cours...'
                        : 'Vérifier mon paiement',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/subscription_plan.dart';
import '../providers/account_state.dart';
import '../services/geniuspay_service.dart';
import 'checkout_screen.dart';

class SubscriptionScreen extends StatefulWidget {
  final bool isPickerMode;
  final ValueChanged<String>? onPlanSelected;

  const SubscriptionScreen({
    super.key,
    this.isPickerMode = false,
    this.onPlanSelected,
  });

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static const Map<String, int> _promoCodes = {
    'VYBE20': 20,
    'WAVEFLIX25': 25,
    'AFRIQUE50': 50,
  };

  late bool _annualBilling;
  final TextEditingController _promoController = TextEditingController();
  String? _activePromoCode;
  String? _promoError;

  @override
  void initState() {
    super.initState();
    _annualBilling = context.read<AccountState>().isAnnualBilling;
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  int get _activeDiscountPct =>
      _activePromoCode == null ? 0 : (_promoCodes[_activePromoCode] ?? 0);

  int _baseAmountXof(SubscriptionPlan plan) =>
      (_annualBilling ? plan.annualPrice : plan.monthlyPrice).round();

  int _discountedAmountXof(SubscriptionPlan plan) {
    final base = _baseAmountXof(plan);
    final pct = _activeDiscountPct;
    if (pct <= 0) return base;
    final discounted = (base * (100 - pct) / 100).round();
    return discounted < 100 ? 100 : discounted;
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

  String _formattedPriceWithCycle(int amountXof) {
    final suffix = _annualBilling ? '/an' : '/mois';
    return '${_formatFcfa(amountXof)} FCFA$suffix';
  }

  void _applyPromoCode() {
    final normalized = _promoController.text.trim().toUpperCase();
    if (normalized.isEmpty) {
      setState(() {
        _promoError = 'Veuillez saisir un code promotionnel.';
      });
      return;
    }
    final pct = _promoCodes[normalized];
    if (pct == null) {
      setState(() {
        _promoError =
            'Code invalide. Essayez VYBE20, WAVEFLIX25 ou AFRIQUE50.';
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _activePromoCode = normalized;
      _promoError = null;
      _promoController.text = normalized;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Code $normalized appliqué : -$pct % de réduction sur votre forfait !',
        ),
      ),
    );
  }

  void _removePromoCode() {
    setState(() {
      _activePromoCode = null;
      _promoError = null;
      _promoController.clear();
    });
  }

  Future<void> _selectPlan(SubscriptionPlan plan) async {
    if (widget.isPickerMode) {
      widget.onPlanSelected?.call(plan.id);
      if (Navigator.canPop(context)) Navigator.pop(context, plan.id);
      return;
    }

    await _showCheckoutSheet(plan);
  }

  Future<void> _showCheckoutSheet(SubscriptionPlan plan) async {
    final account = context.read<AccountState>();
    final geniusPay = GeniusPayService();
    final baseAmountXof = _baseAmountXof(plan);
    final amountXof = _discountedAmountXof(plan);
    final discountPct = _activeDiscountPct;
    final activePromo = _activePromoCode;
    final hasPromo = activePromo != null && discountPct > 0;
    final formattedFinalAmount = '${_formatFcfa(amountXof)} FCFA';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        bool isCreating = false;
        String? errorText;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Payer avec GeniusPay',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plan.name,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    _annualBilling
                                        ? 'Facturation annuelle (-17%)'
                                        : 'Facturation mensuelle',
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (hasPromo)
                                  Text(
                                    '${_formatFcfa(baseAmountXof)} FCFA',
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 12.5,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: AppTheme.textMuted,
                                    ),
                                  ),
                                Text(
                                  formattedFinalAmount,
                                  style: const TextStyle(
                                    color: AppTheme.primaryRed,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (hasPromo) ...[
                          const SizedBox(height: 10),
                          const Divider(color: AppTheme.divider, height: 1),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.success
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.local_offer_rounded,
                                      color: AppTheme.success,
                                      size: 13,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Code $activePromo (-$discountPct %)',
                                      style: const TextStyle(
                                        color: AppTheme.success,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '-${_formatFcfa(baseAmountXof - amountXof)} FCFA',
                                style: const TextStyle(
                                  color: AppTheme.success,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    geniusPay.isConfigured
                        ? 'Paiement sécurisé Mobile Money & Carte via GeniusPay.'
                        : 'Backend GeniusPay non configuré dans cet APK. Déployez backend/server.js et compilez avec --dart-define=PAYMENTS_BACKEND_URL=https://votre-backend.com.',
                    style: TextStyle(
                      color: geniusPay.isConfigured
                          ? AppTheme.textSecondary
                          : AppTheme.gold,
                      fontSize: 12.5,
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      style: const TextStyle(
                        color: AppTheme.primaryRed,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: (!geniusPay.isConfigured || isCreating)
                          ? null
                          : () async {
                              setSheetState(() {
                                isCreating = true;
                                errorText = null;
                              });
                              try {
                                final session = await geniusPay.createCheckout(
                                  planId: plan.id,
                                  planName: hasPromo
                                      ? '${plan.name} ($activePromo)'
                                      : plan.name,
                                  amountXof: amountXof,
                                  customerEmail: account.userEmail,
                                  isAnnual: _annualBilling,
                                );
                                if (!sheetCtx.mounted) return;
                                Navigator.pop(sheetCtx);
                                final paid = await Navigator.of(context).push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => CheckoutScreen(
                                      session: session,
                                      planName: plan.name,
                                      amountLabel: formattedFinalAmount,
                                    ),
                                  ),
                                );
                                if (paid == true && mounted) {
                                  await account.changePlan(
                                    plan.id,
                                    annual: _annualBilling,
                                  );
                                }
                              } catch (e) {
                                setSheetState(() {
                                  isCreating = false;
                                  errorText = e.toString();
                                });
                              }
                            },
                      child: isCreating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Payer $formattedFinalAmount via GeniusPay',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    geniusPay.dispose();
  }

  Future<void> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(title),
        content: Text(
          message,
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();
    final isWide = !Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          widget.isPickerMode ? 'Choisir un forfait' : 'Abonnement',
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.horizontalPadding(context),
          vertical: 16,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isPickerMode) ...[
                  _StatusBanner(
                    plan: account.currentPlan,
                    status: account.subscriptionStatus,
                    isAnnual: account.isAnnualBilling,
                    last4: account.paymentMethodLast4,
                  ),
                  const SizedBox(height: 20),
                ],
                // Billing cycle toggle
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.divider),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _BillingToggleChip(
                          label: 'Mensuel',
                          selected: !_annualBilling,
                          onTap: () => setState(() => _annualBilling = false),
                        ),
                        _BillingToggleChip(
                          label: 'Annuel',
                          badge: '-17%',
                          selected: _annualBilling,
                          onTap: () => setState(() => _annualBilling = true),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Carte Code promotionnel
                _PromoCodeCard(
                  controller: _promoController,
                  activeCode: _activePromoCode,
                  discountPct: _activeDiscountPct,
                  errorText: _promoError,
                  onApply: _applyPromoCode,
                  onRemove: _removePromoCode,
                ),
                const SizedBox(height: 22),
                // Responsive plan cards
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: SubscriptionPlans.all.map((plan) {
                      final isCurrent =
                          !widget.isPickerMode &&
                          account.currentPlan.id == plan.id &&
                          account.isAnnualBilling == _annualBilling;
                      final discounted = _discountedAmountXof(plan);
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: _PlanCard(
                            plan: plan,
                            annual: _annualBilling,
                            isCurrent: isCurrent,
                            isPickerMode: widget.isPickerMode,
                            discountedPriceLabel: _activePromoCode == null
                                ? null
                                : _formattedPriceWithCycle(discounted),
                            activePromoCode: _activePromoCode,
                            discountPct: _activeDiscountPct,
                            onTap: () => _selectPlan(plan),
                          ),
                        ),
                      );
                    }).toList(),
                  )
                else
                  Column(
                    children: SubscriptionPlans.all.map((plan) {
                      final isCurrent =
                          !widget.isPickerMode &&
                          account.currentPlan.id == plan.id &&
                          account.isAnnualBilling == _annualBilling;
                      final discounted = _discountedAmountXof(plan);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _PlanCard(
                          plan: plan,
                          annual: _annualBilling,
                          isCurrent: isCurrent,
                          isPickerMode: widget.isPickerMode,
                          discountedPriceLabel: _activePromoCode == null
                              ? null
                              : _formattedPriceWithCycle(discounted),
                          activePromoCode: _activePromoCode,
                          discountPct: _activeDiscountPct,
                          onTap: () => _selectPlan(plan),
                        ),
                      );
                    }).toList(),
                  ),
                if (!widget.isPickerMode) ...[
                  const SizedBox(height: 24),
                  // Pause / Resume / Cancel controls
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      if (account.subscriptionStatus == 'Actif')
                        OutlinedButton.icon(
                          icon: const Icon(Icons.pause_circle_outline_rounded),
                          label: const Text('Mettre en pause'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textPrimary,
                            side: const BorderSide(color: AppTheme.divider),
                          ),
                          onPressed: () => _confirmAction(
                            title: 'Mettre l’abonnement en pause ?',
                            message:
                                'Votre compte restera sauvegardé et vous pourrez reprendre à tout moment.',
                            confirmLabel: 'Mettre en pause',
                            action: account.pauseSubscription,
                          ),
                        )
                      else
                        FilledButton.icon(
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: const Text('Reprendre l’abonnement'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: account.resumeSubscription,
                        ),
                      if (account.subscriptionStatus != 'Annulé')
                        OutlinedButton.icon(
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Annuler l’abonnement'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRed,
                            side: BorderSide(
                              color: AppTheme.primaryRed.withValues(alpha: 0.5),
                            ),
                          ),
                          onPressed: () => _confirmAction(
                            title: 'Annuler l’abonnement ?',
                            message:
                                'Vous perdrez l’accès aux avantages de votre forfait à la fin de la période.',
                            confirmLabel: 'Confirmer l’annulation',
                            action: account.cancelSubscription,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Historique de facturation',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _BillingHistoryTable(invoices: account.billingHistory),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final SubscriptionPlan plan;
  final String status;
  final bool isAnnual;
  final String last4;

  const _StatusBanner({
    required this.plan,
    required this.status,
    required this.isAnnual,
    required this.last4,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor = switch (status) {
      'Actif' => AppTheme.success,
      'En pause' => AppTheme.gold,
      _ => AppTheme.primaryRed,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      plan.name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${plan.priceLabel(annual: isAnnual)} • Carte •••• $last4',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_rounded, color: AppTheme.gold, size: 28),
        ],
      ),
    );
  }
}

class _BillingToggleChip extends StatelessWidget {
  final String label;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _BillingToggleChip({
    required this.label,
    this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryRed : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : AppTheme.success,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    color: selected ? AppTheme.primaryRed : Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PromoCodeCard extends StatelessWidget {
  final TextEditingController controller;
  final String? activeCode;
  final int discountPct;
  final String? errorText;
  final VoidCallback onApply;
  final VoidCallback onRemove;

  const _PromoCodeCard({
    required this.controller,
    required this.activeCode,
    required this.discountPct,
    required this.errorText,
    required this.onApply,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasActivePromo = activeCode != null && discountPct > 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasActivePromo
              ? AppTheme.success.withValues(alpha: 0.55)
              : AppTheme.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.confirmation_number_rounded,
                  color: AppTheme.gold,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Code promotionnel',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Profitez d\'une réduction immédiate sur votre abonnement',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onApply(),
                  decoration: const InputDecoration(
                    hintText: 'Saisir un code (ex. VYBE20)',
                    prefixIcon: Icon(Icons.local_offer_outlined, size: 19),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onApply,
                  child: const Text(
                    'Appliquer',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          if (errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              errorText!,
              style: const TextStyle(
                color: AppTheme.primaryRed,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (hasActivePromo) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.success.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.success,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Code actif : $activeCode (-$discountPct % de réduction)',
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onRemove,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text(
                      'Retirer',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool annual;
  final bool isCurrent;
  final bool isPickerMode;
  final String? discountedPriceLabel;
  final String? activePromoCode;
  final int discountPct;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.annual,
    required this.isCurrent,
    required this.isPickerMode,
    this.discountedPriceLabel,
    this.activePromoCode,
    this.discountPct = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPremium = plan.id == SubscriptionPlans.premium.id;
    final hasDiscount =
        discountedPriceLabel != null && activePromoCode != null && discountPct > 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCurrent
              ? AppTheme.primaryRed
              : (isPremium ? AppTheme.gold.withValues(alpha: 0.6) : AppTheme.divider),
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isPremium
                      ? AppTheme.gold.withValues(alpha: 0.16)
                      : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  plan.highlightLabel,
                  style: TextStyle(
                    color: isPremium ? AppTheme.gold : AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  plan.qualityBadge,
                  style: const TextStyle(
                    color: AppTheme.primaryRed,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            plan.name,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          if (hasDiscount) ...[
            Row(
              children: [
                Text(
                  plan.priceLabel(annual: annual),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '-$discountPct %',
                    style: const TextStyle(
                      color: AppTheme.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              discountedPriceLabel!,
              style: const TextStyle(
                color: AppTheme.primaryRed,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ] else
            Text(
              plan.priceLabel(annual: annual),
              style: const TextStyle(
                color: AppTheme.primaryRed,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          const SizedBox(height: 14),
          const Divider(color: AppTheme.divider),
          const SizedBox(height: 10),
          ...plan.features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.success,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: isCurrent ? null : onTap,
              style: FilledButton.styleFrom(
                backgroundColor:
                    isCurrent ? AppTheme.surfaceElevated : AppTheme.primaryRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isCurrent
                    ? 'Forfait actuel'
                    : (isPickerMode ? 'Sélectionner' : 'Choisir ce forfait'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillingHistoryTable extends StatelessWidget {
  final List<BillingInvoice> invoices;

  const _BillingHistoryTable({required this.invoices});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: [
          for (var i = 0; i < invoices.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.divider),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoices[i].planName,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${invoices[i].dateLabel} • ${invoices[i].id}',
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    invoices[i].amount,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      invoices[i].status,
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

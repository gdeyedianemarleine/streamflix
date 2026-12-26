import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  late bool _annualBilling;

  @override
  void initState() {
    super.initState();
    _annualBilling = context.read<AccountState>().isAnnualBilling;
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
    final amountXof = (_annualBilling ? plan.annualPrice : plan.monthlyPrice).round();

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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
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
                        Text(
                          plan.formattedAmount(annual: _annualBilling),
                          style: const TextStyle(
                            color: AppTheme.primaryRed,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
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
                                  planName: plan.name,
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
                                      amountLabel: plan.formattedAmount(
                                        annual: _annualBilling,
                                      ),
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
                          : const Text(
                              'Continuer vers GeniusPay',
                              style: TextStyle(fontWeight: FontWeight.w700),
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
                const SizedBox(height: 24),
                // Responsive plan cards
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: SubscriptionPlans.all.map((plan) {
                      final isCurrent =
                          !widget.isPickerMode &&
                          account.currentPlan.id == plan.id &&
                          account.isAnnualBilling == _annualBilling;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: _PlanCard(
                            plan: plan,
                            annual: _annualBilling,
                            isCurrent: isCurrent,
                            isPickerMode: widget.isPickerMode,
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
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _PlanCard(
                          plan: plan,
                          annual: _annualBilling,
                          isCurrent: isCurrent,
                          isPickerMode: widget.isPickerMode,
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

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool annual;
  final bool isCurrent;
  final bool isPickerMode;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.annual,
    required this.isCurrent,
    required this.isPickerMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPremium = plan.id == SubscriptionPlans.premium.id;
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

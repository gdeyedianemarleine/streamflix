import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/user_profile.dart';
import '../providers/account_state.dart';
import '../providers/locale_state.dart';
import 'auth_security_screen.dart';
import 'devices_screen.dart';
import 'help_center_screen.dart';
import 'network_settings_screen.dart';
import 'profiles_screen.dart';
import 'rentals_screen.dart';
import 'subscription_screen.dart';

class AccountScreen extends StatelessWidget {
  final VoidCallback? onSignedOut;
  final VoidCallback? onSwitchProfile;

  const AccountScreen({
    super.key,
    this.onSignedOut,
    this.onSwitchProfile,
  });

  Future<void> _showQualityPicker(
    BuildContext context, {
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              ...options.map(
                (opt) => ListTile(
                  title: Text(opt),
                  trailing: opt == current
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppTheme.primaryRed,
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, opt),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) onSelected(chosen);
  }

  Future<void> _showPaymentSheet(BuildContext context) async {
    final account = context.read<AccountState>();
    final controller = TextEditingController(text: account.paymentMethodLast4);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Moyen de paiement',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 4,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: '4 derniers chiffres de la carte',
                prefixIcon: Icon(Icons.credit_card_rounded),
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryRed,
                ),
                onPressed: () async {
                  await account.updatePaymentMethod(controller.text);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Mettre à jour'),
              ),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();
    final profile = account.activeProfile;
    final plan = account.currentPlan;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Compte & Paramètres')),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.horizontalPadding(context),
          vertical: 16,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: profile.avatarColor,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          profile.avatarIcon,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.name,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              account.userEmail.isEmpty
                                  ? 'Compte invité'
                                  : account.userEmail,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          if (onSwitchProfile != null) {
                            onSwitchProfile!();
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProfilesScreen(),
                              ),
                            );
                          }
                        },
                        child: const Text(
                          'Changer',
                          style: TextStyle(color: AppTheme.primaryRed),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Subscription Card
                _SectionCard(
                  title: 'Abonnement & Facturation',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.workspace_premium_rounded,
                        color: AppTheme.gold,
                      ),
                      title: Text(
                        'Forfait ${plan.name} (${account.subscriptionStatus})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${plan.priceLabel(annual: account.isAnnualBilling)} • ${plan.resolution}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryRed,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SubscriptionScreen(),
                          ),
                        ),
                        child: const Text('Gérer'),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.credit_card_rounded),
                      title: const Text('Moyen de paiement'),
                      subtitle: Text(
                        'Visa •••• ${account.paymentMethodLast4}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showPaymentSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Playback & Downloads
                _SectionCard(
                  title: 'Lecture & Téléchargements',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.high_quality_rounded),
                      title: const Text('Qualité vidéo'),
                      subtitle: Text(
                        account.videoQuality,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showQualityPicker(
                        context,
                        title: 'Qualité vidéo',
                        options: const [
                          'Auto',
                          'Standard',
                          'Haute (1080p)',
                          '4K Ultra HD',
                        ],
                        current: account.videoQuality,
                        onSelected: account.setVideoQuality,
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.network_check_rounded),
                      title: const Text('Streaming & Réseau'),
                      subtitle: const Text(
                        'Buffering adaptatif, Wi-Fi HD & cache',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NetworkSettingsScreen(),
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.download_for_offline_rounded),
                      title: const Text('Qualité de téléchargement'),
                      subtitle: Text(
                        account.downloadQuality,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showQualityPicker(
                        context,
                        title: 'Qualité de téléchargement',
                        options: const ['Standard', 'Haute'],
                        current: account.downloadQuality,
                        onSelected: account.setDownloadQuality,
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.wifi_rounded),
                      title: const Text('Télécharger en Wi-Fi uniquement'),
                      value: account.wifiOnlyDownloads,
                      activeThumbColor: AppTheme.primaryRed,
                      onChanged: account.setWifiOnlyDownloads,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.skip_next_rounded),
                      title: const Text('Lecture auto de l’épisode suivant'),
                      value: profile.autoplayNext,
                      activeThumbColor: AppTheme.primaryRed,
                      onChanged: (v) => account.updateProfile(
                        profile.copyWith(autoplayNext: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.preview_rounded),
                      title: const Text('Lecture auto des aperçus'),
                      value: profile.autoplayPreviews,
                      activeThumbColor: AppTheme.primaryRed,
                      onChanged: (v) => account.updateProfile(
                        profile.copyWith(autoplayPreviews: v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Parental Controls & Profiles
                _SectionCard(
                  title: 'Profils & Contrôle parental',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.groups_rounded),
                      title: const Text('Gérer les profils'),
                      subtitle: Text(
                        '${account.profiles.length} profils configurés',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfilesScreen(),
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.shield_outlined),
                      title: const Text('Classification maximale'),
                      subtitle: Text(
                        'Profil ${profile.name} : ${profile.maturityRating}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showQualityPicker(
                        context,
                        title: 'Classification maximale',
                        options: UserProfile.maturityRatings,
                        current: profile.maturityRating,
                        onSelected: (rating) => account.updateProfile(
                          profile.copyWith(
                            maturityRating: rating,
                            isKids: rating == 'Tous' || rating == '7+',
                          ),
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.devices_rounded),
                      title: const Text('Appareils & Transfert de profil'),
                      subtitle: const Text(
                        'Gérer les sessions actives et l’historique',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DevicesScreen(),
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_user_rounded),
                      title: const Text('Sécurité, 2FA & Confidentialité'),
                      subtitle: const Text(
                        '2FA, historique de connexion, consentements & RGPD',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AuthSecurityScreen(),
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.shopping_bag_rounded),
                      title: const Text('Mes Locations & Achats VOD'),
                      subtitle: const Text(
                        'Orange Money, MTN MoMo, Wave, Visa/Mastercard',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RentalsScreen(),
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.divider),
                    Builder(
                      builder: (ctx) {
                        final locale = ctx.watch<LocaleState>();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.language_rounded),
                          title: const Text('Langue de l’interface'),
                          subtitle: Text(
                            locale.isFrench ? 'Français (FR)' : 'English (EN)',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: const Icon(Icons.swap_horiz_rounded),
                          onTap: locale.toggleLanguage,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Help / FAQ
                _SectionCard(
                  title: 'Aide & Support',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.support_agent_rounded),
                      title: const Text('Centre d’aide, DNS & VPN, DMCA'),
                      subtitle: const Text(
                        'FAQ filtrable & formulaire Écrire au staff',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HelpCenterScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Se déconnecter'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryRed,
                      side: BorderSide(
                        color: AppTheme.primaryRed.withValues(alpha: 0.6),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      await account.signOut();
                      if (!context.mounted) return;
                      if (onSignedOut != null) {
                        onSignedOut!();
                      } else if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

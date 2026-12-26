import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

class _FaqItem {
  final String category;
  final String question;
  final String answer;
  final IconData icon;

  const _FaqItem({
    required this.category,
    required this.question,
    required this.answer,
    required this.icon,
  });
}

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String _searchQuery = '';
  String _selectedCategory = 'Lecture & Streaming';

  static const List<String> _reportCategories = [
    'Lecture & Streaming',
    'Abonnement & Facturation',
    'Téléchargements',
    'Contrôle parental',
    'DNS & VPN',
    'DMCA / Contenu',
    'Autre demande',
  ];

  static const List<_FaqItem> _faqs = [
    _FaqItem(
      category: 'Streaming',
      question: 'La vidéo ne se charge pas ou coupe souvent, que faire ?',
      answer:
          'Vérifiez votre connexion Wi-Fi ou 4G/5G, puis essayez de réduire la qualité dans Paramètres > Qualité vidéo. Fermez les applications gourmandes en bande passante et rechargez le lecteur.',
      icon: Icons.play_circle_outline_rounded,
    ),
    _FaqItem(
      category: 'Abonnements',
      question: 'Comment changer de formule ou suspendre mon abonnement ?',
      answer:
          'Rendez-vous dans Mon Compte > Abonnement pour passer entre Standard avec pub, Standard et Premium (4K HDR), basculer en facturation annuelle ou mettre votre abonnement en pause sans frais.',
      icon: Icons.credit_card_rounded,
    ),
    _FaqItem(
      category: 'Téléchargements',
      question: 'Où retrouver mes films et épisodes hors ligne ?',
      answer:
          'Ouvrez l’onglet Téléchargements. Vous pouvez activer l’option « Wi-Fi uniquement » et choisir la qualité de téléchargement pour économiser l’espace de stockage de votre appareil.',
      icon: Icons.download_for_offline_outlined,
    ),
    _FaqItem(
      category: 'Contrôle parental',
      question: 'Comment protéger un profil avec un code PIN ?',
      answer:
          'Dans Gérer les profils, sélectionnez le profil souhaité, activez le verrouillage par code PIN à 4 chiffres et définissez la classification d’âge (Tous, 7+, 12+, 16+, 18+).',
      icon: Icons.lock_outline_rounded,
    ),
    _FaqItem(
      category: 'DNS & VPN',
      question: 'Le domaine WaveWatch est bloqué par mon opérateur (DNS & VPN) ?',
      answer:
          'Certains fournisseurs d’accès bloquent l’accès via leurs DNS par défaut. Configurez un DNS sécurisé (ex : Cloudflare 1.1.1.1 ou Google 8.8.8.8) ou activez un VPN fiable pour rétablir l’accès stable à WaveWatch.',
      icon: Icons.vpn_lock_rounded,
    ),
    _FaqItem(
      category: 'DMCA',
      question: 'Comment soumettre une demande de retrait ou un signalement DMCA ?',
      answer:
          'WaveWatch respecte les demandes DMCA valides. Utilisez le formulaire ci-dessous en sélectionnant la catégorie « DMCA / Contenu » et précisez l’URL exacte concernée ainsi que vos justificatifs de droits.',
      icon: Icons.gavel_rounded,
    ),
  ];

  List<_FaqItem> get _filteredFaqs {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _faqs;
    return _faqs.where((item) {
      return item.category.toLowerCase().contains(q) ||
          item.question.toLowerCase().contains(q) ||
          item.answer.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submitReport() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final category = _selectedCategory;
    _messageController.clear();
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.surfaceElevated,
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppTheme.success),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Message envoyé au staff ($category). Réponse sous 24h.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = Responsive.horizontalPadding(context);
    final faqs = _filteredFaqs;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Centre d’aide & Support'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 36),
        children: [
          _buildSearchField(),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Questions fréquentes',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${faqs.length} résultat${faqs.length > 1 ? 's' : ''}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (faqs.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.divider),
              ),
              child: const Column(
                children: [
                  Icon(Icons.search_off_rounded,
                      size: 36, color: AppTheme.textMuted),
                  SizedBox(height: 8),
                  Text(
                    'Aucune réponse trouvée pour cette recherche.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            )
          else
            ...faqs.map(_buildFaqTile),
          const SizedBox(height: 26),
          _buildSupportForm(),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        hintText: 'Rechercher (streaming, DNS, VPN, DMCA, PIN…)',
        prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textMuted),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted),
              )
            : null,
      ),
    );
  }

  Widget _buildFaqTile(_FaqItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          iconColor: AppTheme.primaryRed,
          collapsedIconColor: AppTheme.textSecondary,
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: AppTheme.textPrimary, size: 20),
          ),
          title: Text(
            item.question,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              item.category,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11.5,
              ),
            ),
          ),
          children: [
            Text(
              item.answer,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportForm() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.support_agent_rounded, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Écrire au staff / Signaler un problème',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Notre équipe WaveWatch vous répondra dans les plus brefs délais.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              dropdownColor: AppTheme.surfaceElevated,
              decoration: const InputDecoration(
                labelText: 'Catégorie',
                labelStyle: TextStyle(color: AppTheme.textSecondary),
              ),
              items: _reportCategories.map((category) {
                return DropdownMenuItem<String>(
                  value: category,
                  child: Text(
                    category,
                    style: const TextStyle(color: AppTheme.textPrimary),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _messageController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText:
                    'Décrivez votre problème ou votre demande (titre concerné, appareil, message d’erreur…)',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return 'Veuillez saisir un message avant d’envoyer.';
                }
                if (text.length < 10) {
                  return 'Merci de détailler un peu plus (10 caractères min.).';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitReport,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text(
                  'Envoyer au support',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dictionnaire bilingue FR / EN centralisé pour WaveFlix (VYBE).
class AppStrings {
  AppStrings._();

  static const String defaultLanguage = 'fr';
  static const List<String> supportedLanguages = ['fr', 'en'];

  static bool isSupported(String langCode) {
    return supportedLanguages.contains(_normalize(langCode));
  }

  static String languageLabel(String langCode) {
    return _normalize(langCode) == 'en' ? 'English' : 'Français';
  }

  /// Retourne la chaîne traduite pour [key] dans [langCode] (`'fr'` ou `'en'`).
  /// Retombe proprement sur le français, puis l'anglais, puis [key].
  static String t(String key, String langCode) {
    final normalized = _normalize(langCode);
    final primary = normalized == 'en' ? en : fr;
    return primary[key] ?? fr[key] ?? en[key] ?? key;
  }

  static String _normalize(String langCode) {
    final lower = langCode.trim().toLowerCase();
    if (lower.startsWith('en')) return 'en';
    return 'fr';
  }

  static const Map<String, String> fr = {
    // ── Navigation ──────────────────────────────────────────────────────────
    'nav_home': 'Accueil',
    'nav_catalog': 'Catalogue',
    'nav_search': 'Recherche',
    'nav_live': 'Direct TV',
    'nav_audio': 'Audio',
    'nav_my_list': 'Ma Liste',
    'nav_downloads': 'Téléchargements',
    'nav_account': 'Compte',
    'nav_new_hot': 'Nouveautés',
    'nav_games': 'Jeux',
    'nav_collections': 'Collections',
    'nav_calendar': 'Calendrier',
    'nav_profiles': 'Profils',
    'nav_back': 'Retour',
    'nav_close': 'Fermer',

    // ── Authentification & Sécurité ─────────────────────────────────────────
    'auth_sign_in': 'Se connecter',
    'auth_sign_up': "S'inscrire",
    'auth_sign_out': 'Se déconnecter',
    'auth_email': 'Adresse e-mail',
    'auth_password': 'Mot de passe',
    'auth_new_password': 'Nouveau mot de passe',
    'auth_confirm_password': 'Confirmer le mot de passe',
    'auth_phone_login': 'Connexion par téléphone',
    'auth_phone_subtitle':
        'Recevez un code OTP à 6 chiffres par SMS pour accéder à votre compte.',
    'auth_phone_number': 'Numéro de téléphone',
    'auth_country_code': 'Indicatif pays',
    'auth_select_country': 'Choisir un pays',
    'auth_send_otp': 'Recevoir le code OTP',
    'auth_verify_otp': 'Vérifier le code',
    'auth_otp_title': 'Vérification par SMS',
    'auth_otp_subtitle': 'Saisissez le code à 6 chiffres envoyé au',
    'auth_otp_sent': 'Code de vérification envoyé par SMS.',
    'auth_otp_demo_hint': 'Code SMS reçu (démo) :',
    'auth_otp_invalid': 'Code OTP invalide. Vérifiez les 6 chiffres saisis.',
    'auth_otp_resend': 'Renvoyer le code',
    'auth_otp_resend_in': 'Renvoyer dans',
    'auth_edit_phone': 'Modifier le numéro',
    'auth_phone_invalid': 'Veuillez saisir un numéro de téléphone valide.',
    'auth_forgot_password': 'Mot de passe oublié',
    'auth_forgot_subtitle':
        'Vérifiez votre numéro par SMS pour réinitialiser votre mot de passe.',
    'auth_reset_password': 'Réinitialiser le mot de passe',
    'auth_reset_step_subtitle':
        'Choisissez un nouveau mot de passe sécurisé d’au moins 6 caractères.',
    'auth_reset_success':
        'Mot de passe réinitialisé avec succès. Connexion en cours...',
    'auth_login_success': 'Connexion par téléphone réussie. Bon visionnage !',
    'auth_password_mismatch': 'Les mots de passe ne correspondent pas.',
    'auth_password_too_short':
        'Le mot de passe doit contenir au moins 6 caractères.',
    'auth_security_title': 'Sécurité & Confidentialité',
    'auth_security_banner_title': 'Protection du compte VYBE',
    'auth_security_banner_subtitle':
        'Gérez votre double authentification, vos consentements IA et votre historique de connexions.',
    'auth_2fa_section': 'Double authentification (2FA)',
    'auth_2fa_title': 'Activer la double authentification',
    'auth_2fa_subtitle':
        'Exige un code OTP à 6 chiffres lors de toute connexion depuis un nouvel appareil.',
    'auth_2fa_method_sms': 'SMS OTP',
    'auth_2fa_method_app': "Application d'authentification",
    'auth_2fa_enabled': 'Double authentification activée.',
    'auth_2fa_disabled': 'Double authentification désactivée.',
    'auth_2fa_badge_on': 'Protégé',
    'auth_2fa_badge_off': 'Désactivé',
    'auth_privacy_section': 'Confidentialité & Personnalisation IA',
    'auth_privacy_ai': 'Recommandations IA personnalisées',
    'auth_privacy_ai_subtitle':
        'Utilise votre historique pour adapter les films, séries et playlists suggérés.',
    'auth_privacy_analytics': 'Analytique & qualité du streaming',
    'auth_privacy_analytics_subtitle':
        'Partage des diagnostics anonymisés pour optimiser le débit et réduire la latence.',
    'auth_privacy_marketing': 'Offres & nouveautés par notification',
    'auth_privacy_marketing_subtitle':
        'Recevez les avant-premières, offres partenaires et promotions WaveFlix.',
    'auth_login_history': 'Historique des connexions récentes',
    'auth_login_history_subtitle':
        'Derniers appareils, horodatages et adresses IP ayant accédé au compte.',
    'auth_current_session': 'Session actuelle',
    'auth_verified_session': 'Vérifiée',
    'auth_otp_session': 'Via OTP',
    'auth_danger_zone': 'Zone sensible',
    'auth_delete_account': 'Supprimer mon compte',
    'auth_delete_account_subtitle':
        "Droit à l'effacement : supprime définitivement vos profils, préférences et données locales.",
    'auth_delete_account_confirm_title': 'Supprimer définitivement le compte ?',
    'auth_delete_account_confirm_body':
        'Cette action est irréversible. Vous serez déconnecté et toutes vos données locales (profils, préférences, consentements, historique) seront effacées.',
    'auth_delete_account_type_hint': 'Saisissez SUPPRIMER pour confirmer',
    'auth_delete_account_keyword': 'SUPPRIMER',
    'auth_delete_account_cta': 'Effacer définitivement',
    'auth_account_deleted':
        'Votre compte a été déconnecté et vos données locales ont été effacées.',

    // ── Paramètres ──────────────────────────────────────────────────────────
    'settings_title': 'Paramètres',
    'settings_language': 'Langue de l’application',
    'settings_language_fr': 'Français',
    'settings_language_en': 'English',
    'settings_theme': 'Apparence',
    'settings_dark_mode': 'Mode sombre',
    'settings_light_mode': 'Mode clair',
    'settings_notifications': 'Notifications',
    'settings_parental_controls': 'Contrôle parental',
    'settings_devices': 'Appareils connectés',
    'settings_network': 'Streaming & Réseau',
    'settings_help_center': 'Centre d’aide',
    'settings_security_privacy': 'Sécurité & Confidentialité',
    'settings_save': 'Enregistrer',
    'settings_cancel': 'Annuler',
    'settings_confirm': 'Confirmer',
    'settings_continue': 'Continuer',
    'settings_change': 'Changer',

    // ── Streaming & Lecture ─────────────────────────────────────────────────
    'stream_play': 'Lecture',
    'stream_resume': 'Reprendre',
    'stream_pause': 'Pause',
    'stream_trailer': 'Bande-annonce',
    'stream_episodes': 'Épisodes',
    'stream_seasons': 'Saisons',
    'stream_quality': 'Qualité vidéo',
    'stream_subtitles': 'Sous-titres',
    'stream_audio_tracks': 'Pistes audio',
    'stream_cast': 'Diffuser sur un écran',
    'stream_watch_party': 'Watch Party',
    'stream_live_now': 'En direct',
    'stream_download': 'Télécharger',
    'stream_downloaded': 'Téléchargé',
    'stream_wifi_only': 'Wi-Fi uniquement',
    'stream_autoplay_next': 'Épisode suivant automatique',
    'stream_add_to_list': 'Ajouter à Ma Liste',
    'stream_in_my_list': 'Dans Ma Liste',

    // ── Facturation & Abonnements ───────────────────────────────────────────
    'billing_title': 'Abonnement & Facturation',
    'billing_subscription': 'Abonnement',
    'billing_plans': 'Forfaits disponibles',
    'billing_monthly': 'Mensuel',
    'billing_annual': 'Annuel',
    'billing_payment_method': 'Moyen de paiement',
    'billing_invoices': 'Historique des factures',
    'billing_active': 'Actif',
    'billing_paused': 'En pause',
    'billing_cancelled': 'Annulé',
    'billing_paid': 'Payé',
    'billing_subscribe': "S'abonner",
    'billing_manage': 'Gérer',
    'billing_mobile_money': 'Mobile Money',
    'billing_card': 'Carte bancaire',

    // ── Administration ──────────────────────────────────────────────────────
    'admin_title': 'Administration',
    'admin_dashboard': 'Tableau de bord',
    'admin_users': 'Utilisateurs',
    'admin_catalog': 'Gestion du catalogue',
    'admin_analytics': 'Analytiques',
    'admin_revenue': 'Revenus',
    'admin_publish': 'Publier un contenu',
    'admin_settings': 'Configuration plateforme',
    'admin_roles': 'Rôles & Permissions',
    'admin_audit_logs': "Journal d'audit",

    // ── Modération ──────────────────────────────────────────────────────────
    'mod_title': 'Modération',
    'mod_queue': 'File de modération',
    'mod_report': 'Signaler',
    'mod_approve': 'Approuver',
    'mod_reject': 'Rejeter',
    'mod_flag': 'Marquer pour révision',
    'mod_suspend': 'Suspendre',
    'mod_dmca': 'Réclamation DMCA',
    'mod_reported_content': 'Contenus signalés',
    'mod_pending_review': 'En attente de revue',
    'mod_resolved': 'Résolu',

    // ── Locations (TVOD / VOD) ──────────────────────────────────────────────
    'rental_title': 'Locations & Achats',
    'rental_rent': 'Louer',
    'rental_buy': 'Acheter',
    'rental_active': 'Locations actives',
    'rental_expired': 'Expirée',
    'rental_expires_in': 'Expire dans',
    'rental_watch_now': 'Regarder maintenant',
    'rental_history': 'Historique des locations',
    'rental_price_48h': 'Location 48 h',
    'rental_confirm': 'Confirmer la location',

    // ── États vides & Erreurs ───────────────────────────────────────────────
    'empty_generic_title': 'Aucun contenu disponible',
    'empty_generic_subtitle':
        'Revenez plus tard ou explorez une autre catégorie.',
    'empty_list_title': 'Votre liste est vide',
    'empty_list_subtitle':
        'Ajoutez des films et séries pour les retrouver facilement ici.',
    'empty_search_title': 'Aucun résultat trouvé',
    'empty_search_subtitle':
        'Essayez un autre titre, acteur ou genre du catalogue.',
    'empty_downloads_title': 'Aucun téléchargement',
    'empty_downloads_subtitle':
        'Téléchargez vos titres favoris pour les regarder hors connexion.',
    'empty_rentals_title': 'Aucune location active',
    'empty_rentals_subtitle':
        'Louez des avant-premières cinéma et retrouvez-les ici pendant 48 h.',
    'empty_notifications_title': 'Aucune nouvelle notification',
    'error_generic': 'Une erreur inattendue est survenue.',
    'error_network':
        'Connexion réseau indisponible. Vérifiez votre accès Internet.',
    'error_timeout': 'Le serveur met trop de temps à répondre. Réessayez.',
    'error_unauthorized':
        'Session expirée ou accès non autorisé. Reconnectez-vous.',
    'error_retry': 'Réessayer',
    'status_loading': 'Chargement...',
    'status_success': 'Opération effectuée avec succès.',
  };

  static const Map<String, String> en = {
    // ── Navigation ──────────────────────────────────────────────────────────
    'nav_home': 'Home',
    'nav_catalog': 'Catalog',
    'nav_search': 'Search',
    'nav_live': 'Live TV',
    'nav_audio': 'Audio',
    'nav_my_list': 'My List',
    'nav_downloads': 'Downloads',
    'nav_account': 'Account',
    'nav_new_hot': 'New & Hot',
    'nav_games': 'Games',
    'nav_collections': 'Collections',
    'nav_calendar': 'Calendar',
    'nav_profiles': 'Profiles',
    'nav_back': 'Back',
    'nav_close': 'Close',

    // ── Authentication & Security ───────────────────────────────────────────
    'auth_sign_in': 'Sign in',
    'auth_sign_up': 'Sign up',
    'auth_sign_out': 'Sign out',
    'auth_email': 'Email address',
    'auth_password': 'Password',
    'auth_new_password': 'New password',
    'auth_confirm_password': 'Confirm password',
    'auth_phone_login': 'Phone sign-in',
    'auth_phone_subtitle':
        'Receive a 6-digit SMS OTP code to access your account.',
    'auth_phone_number': 'Phone number',
    'auth_country_code': 'Country code',
    'auth_select_country': 'Select country',
    'auth_send_otp': 'Send OTP code',
    'auth_verify_otp': 'Verify code',
    'auth_otp_title': 'SMS Verification',
    'auth_otp_subtitle': 'Enter the 6-digit code sent to',
    'auth_otp_sent': 'Verification code sent via SMS.',
    'auth_otp_demo_hint': 'Received SMS code (demo):',
    'auth_otp_invalid': 'Invalid OTP code. Please check the 6 digits.',
    'auth_otp_resend': 'Resend code',
    'auth_otp_resend_in': 'Resend in',
    'auth_edit_phone': 'Change number',
    'auth_phone_invalid': 'Please enter a valid phone number.',
    'auth_forgot_password': 'Forgot password',
    'auth_forgot_subtitle':
        'Verify your phone number via SMS to reset your password.',
    'auth_reset_password': 'Reset password',
    'auth_reset_step_subtitle':
        'Choose a secure new password of at least 6 characters.',
    'auth_reset_success': 'Password reset successfully. Signing you in...',
    'auth_login_success': 'Phone sign-in successful. Enjoy watching!',
    'auth_password_mismatch': 'Passwords do not match.',
    'auth_password_too_short': 'Password must be at least 6 characters long.',
    'auth_security_title': 'Security & Privacy',
    'auth_security_banner_title': 'VYBE Account Protection',
    'auth_security_banner_subtitle':
        'Manage two-factor authentication, AI privacy consents, and recent sign-in activity.',
    'auth_2fa_section': 'Two-factor authentication (2FA)',
    'auth_2fa_title': 'Enable two-factor authentication',
    'auth_2fa_subtitle':
        'Requires a 6-digit OTP code whenever signing in from a new device.',
    'auth_2fa_method_sms': 'SMS OTP',
    'auth_2fa_method_app': 'Authenticator app',
    'auth_2fa_enabled': 'Two-factor authentication enabled.',
    'auth_2fa_disabled': 'Two-factor authentication disabled.',
    'auth_2fa_badge_on': 'Protected',
    'auth_2fa_badge_off': 'Off',
    'auth_privacy_section': 'Privacy & AI Personalization',
    'auth_privacy_ai': 'Personalized AI recommendations',
    'auth_privacy_ai_subtitle':
        'Uses your watch history to tailor suggested movies, series, and playlists.',
    'auth_privacy_analytics': 'Streaming analytics & diagnostics',
    'auth_privacy_analytics_subtitle':
        'Shares anonymized metrics to optimize playback bitrate and reduce buffering.',
    'auth_privacy_marketing': 'Offers & new release alerts',
    'auth_privacy_marketing_subtitle':
        'Receive early premieres, partner perks, and WaveFlix promotions.',
    'auth_login_history': 'Recent sign-in history',
    'auth_login_history_subtitle':
        'Latest devices, timestamps, and IP locations that accessed your account.',
    'auth_current_session': 'Current session',
    'auth_verified_session': 'Verified',
    'auth_otp_session': 'Via OTP',
    'auth_danger_zone': 'Danger zone',
    'auth_delete_account': 'Delete my account',
    'auth_delete_account_subtitle':
        'Right to erasure: permanently deletes your profiles, preferences, and local data.',
    'auth_delete_account_confirm_title': 'Permanently delete account?',
    'auth_delete_account_confirm_body':
        'This action cannot be undone. You will be signed out and all local data (profiles, preferences, consents, history) will be erased.',
    'auth_delete_account_type_hint': 'Type DELETE to confirm',
    'auth_delete_account_keyword': 'DELETE',
    'auth_delete_account_cta': 'Delete permanently',
    'auth_account_deleted':
        'Your account has been signed out and local data has been erased.',

    // ── Settings ────────────────────────────────────────────────────────────
    'settings_title': 'Settings',
    'settings_language': 'App language',
    'settings_language_fr': 'Français',
    'settings_language_en': 'English',
    'settings_theme': 'Appearance',
    'settings_dark_mode': 'Dark mode',
    'settings_light_mode': 'Light mode',
    'settings_notifications': 'Notifications',
    'settings_parental_controls': 'Parental controls',
    'settings_devices': 'Connected devices',
    'settings_network': 'Streaming & Network',
    'settings_help_center': 'Help center',
    'settings_security_privacy': 'Security & Privacy',
    'settings_save': 'Save',
    'settings_cancel': 'Cancel',
    'settings_confirm': 'Confirm',
    'settings_continue': 'Continue',
    'settings_change': 'Change',

    // ── Streaming & Playback ────────────────────────────────────────────────
    'stream_play': 'Play',
    'stream_resume': 'Resume',
    'stream_pause': 'Pause',
    'stream_trailer': 'Trailer',
    'stream_episodes': 'Episodes',
    'stream_seasons': 'Seasons',
    'stream_quality': 'Video quality',
    'stream_subtitles': 'Subtitles',
    'stream_audio_tracks': 'Audio tracks',
    'stream_cast': 'Cast to screen',
    'stream_watch_party': 'Watch Party',
    'stream_live_now': 'Live now',
    'stream_download': 'Download',
    'stream_downloaded': 'Downloaded',
    'stream_wifi_only': 'Wi-Fi only',
    'stream_autoplay_next': 'Autoplay next episode',
    'stream_add_to_list': 'Add to My List',
    'stream_in_my_list': 'In My List',

    // ── Billing & Subscriptions ─────────────────────────────────────────────
    'billing_title': 'Subscription & Billing',
    'billing_subscription': 'Subscription',
    'billing_plans': 'Available plans',
    'billing_monthly': 'Monthly',
    'billing_annual': 'Annual',
    'billing_payment_method': 'Payment method',
    'billing_invoices': 'Billing invoices',
    'billing_active': 'Active',
    'billing_paused': 'Paused',
    'billing_cancelled': 'Cancelled',
    'billing_paid': 'Paid',
    'billing_subscribe': 'Subscribe',
    'billing_manage': 'Manage',
    'billing_mobile_money': 'Mobile Money',
    'billing_card': 'Credit / Debit Card',

    // ── Admin ───────────────────────────────────────────────────────────────
    'admin_title': 'Administration',
    'admin_dashboard': 'Dashboard',
    'admin_users': 'Users',
    'admin_catalog': 'Catalog management',
    'admin_analytics': 'Analytics',
    'admin_revenue': 'Revenue',
    'admin_publish': 'Publish content',
    'admin_settings': 'Platform settings',
    'admin_roles': 'Roles & Permissions',
    'admin_audit_logs': 'Audit logs',

    // ── Moderation ──────────────────────────────────────────────────────────
    'mod_title': 'Moderation',
    'mod_queue': 'Moderation queue',
    'mod_report': 'Report',
    'mod_approve': 'Approve',
    'mod_reject': 'Reject',
    'mod_flag': 'Flag for review',
    'mod_suspend': 'Suspend',
    'mod_dmca': 'DMCA claim',
    'mod_reported_content': 'Reported content',
    'mod_pending_review': 'Pending review',
    'mod_resolved': 'Resolved',

    // ── Rentals (TVOD) ──────────────────────────────────────────────────────
    'rental_title': 'Rentals & Purchases',
    'rental_rent': 'Rent',
    'rental_buy': 'Buy',
    'rental_active': 'Active rentals',
    'rental_expired': 'Expired',
    'rental_expires_in': 'Expires in',
    'rental_watch_now': 'Watch now',
    'rental_history': 'Rental history',
    'rental_price_48h': '48h Rental',
    'rental_confirm': 'Confirm rental',

    // ── Empty & Error states ────────────────────────────────────────────────
    'empty_generic_title': 'No content available',
    'empty_generic_subtitle': 'Check back later or explore another category.',
    'empty_list_title': 'Your list is empty',
    'empty_list_subtitle':
        'Add movies and series to keep them ready to watch here.',
    'empty_search_title': 'No results found',
    'empty_search_subtitle':
        'Try another title, actor, or genre from the catalog.',
    'empty_downloads_title': 'No downloads yet',
    'empty_downloads_subtitle':
        'Download your favorite titles to watch offline anytime.',
    'empty_rentals_title': 'No active rentals',
    'empty_rentals_subtitle':
        'Rent cinema premieres and watch them here for 48 hours.',
    'empty_notifications_title': 'No new notifications',
    'error_generic': 'An unexpected error occurred.',
    'error_network': 'Network unavailable. Please check your connection.',
    'error_timeout': 'The server took too long to respond. Please retry.',
    'error_unauthorized':
        'Session expired or unauthorized access. Please sign in again.',
    'error_retry': 'Retry',
    'status_loading': 'Loading...',
    'status_success': 'Action completed successfully.',
  };
}

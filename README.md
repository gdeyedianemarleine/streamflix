# WaveFlix — Application Flutter de Streaming

Application mobile & tablette **responsive** inspirée de Netflix, écrite en Flutter, **100 % en français**, avec lecteur natif sans publicité, partage d'écran multi-appareils, téléchargements hors-ligne réels et intégration paiement **GeniusPay (500 FCFA / mois)** via backend sécurisé.

## Fonctionnalités principales
- **Présentation & Onboarding animés** : écran de présentation `SplashScreen` de **10 secondes** (barre de progression fluide, messages rotatifs, bouton *Passer*) + **3 slides d'onboarding**.
- **Compte obligatoire & Multi-profils** : `_AuthGate` oblige l'inscription/connexion avant d'accéder au catalogue ; gestion de profils (*Qui regarde ?*), **mode Kids**, verrouillage **PIN (4 chiffres)** et transfert de profil.
- **Abonnements FCFA (GeniusPay)** : **WaveFlix Illimité (500 FCFA/mois)**, **Pass Famille (1 000 FCFA/mois)**, **Ultra 4K (1 500 FCFA/mois)** avec proxy serveur sécurisé (`backend/server.js`).
- **Catalogue fluide & sans redirection** :
  - Flux HD MP4 directs open-source (`OpenStreamCatalog`) prêts à lire instantanément sans pub ni redirection.
  - Prêt pour n'importe quelle API distante autorisée via `--dart-define=CATALOG_API_URL=https://votre-api.com`.
  - Classement par **type** (`Films`, `Séries`, `Animes`), **année**, **langue** (`VF`, `VOSTFR`, `MULTI`), **catégorie** et **tri**.
- **Lecteur natif avancé** (`video_player`) :
  - Double-tap `-10 s / +10 s` avec animation, ratio (`Ajuster` / `Remplir` / `16:9`), boucle/répéter, vitesses `0.5x–2x`, verrouillage d'écran, *Passer l'intro*, *Épisode suivant*.
  - Personnalisation des sous-titres (`SubtitleStyleSheet`), qualité du flux & santé du buffer (`PlayerQualitySheet`), sauvegarde automatique de la position (`PlaybackService`).
- **Partage d'écran & Multi-appareils** :
  - Écran **Cast & Partage d'écran** (`CastScreen`) avec radar de recherche, partage en direct multi-appareils et télécommande synchronisée.
  - Partage QR visuel (`ShareScreenModal`) avec code de couplage copiable.
- **Mini-lecteur flottant** (`MiniPlayerBar`), **Statistiques & XP**, **Watch Party**, **WaveFlix Live (TV & Radio FM)**, **Calendrier**, **Acteurs**, **Collections / Sagas**, **Jeux & Rétrogaming**, **Appareils & Sécurité**, **Centre d'aide**.

## Icône & APK via GitHub Actions
Le workflow `.github/workflows/build-apk.yml` génère automatiquement :
1. Le projet Android (`android/`) avec permission `INTERNET` et nom **WaveFlix**.
2. Les icônes de lancement adaptatives depuis `assets/icon/app_icon.png` (`flutter_launcher_icons`).
3. L'analyse (`flutter analyze`), les tests (`flutter test`) et l'APK release (`WaveFlix-release.apk`).
4. Une **GitHub Release** téléchargeable en 1 clic.

## Sécurité GeniusPay
Ne commitez **jamais** vos clés secrètes (`GENIUSPAY_API_SECRET`, `GENIUSPAY_WEBHOOK_SECRET`) dans l'APK Flutter. Consultez `.env.example` et `backend/README.md` pour déployer `backend/server.js` sur Vercel/Railway/Render et compiler avec :
```bash
flutter build apk --release --dart-define=PAYMENTS_BACKEND_URL=https://votre-backend.com
```

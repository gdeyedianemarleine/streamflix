# WaveFlix — Application Flutter de streaming

Application mobile **responsive** (mobile, tablette, paysage/desktop) inspirée de Netflix, conçue en Flutter et connectée au site **WaveWatch** (`https://wavewatch.bond/`).

## Fonctionnalités
- **Design Netflix-style sombre & immersif** : bannière Hero plein écran, carrousels horizontaux fluides, animations douces et chargement par squelettes (*shimmer*).
- **Navigation responsive** : `NavigationBar` en bas sur mobile et `NavigationRail` latéral sur tablette / grand écran.
- **Catalogue complet** : Films Tendance, Séries Tendance, Animes Populaires, filtres par genre et recherche instantanée.
- **Fiche détaillée** : synopsis, note, année, qualité, genres, sélecteur de saisons et d'épisodes (séries / animes), titres similaires.
- **Ma Liste & Continuer à regarder** : sauvegardés localement via `shared_preferences`.
- **Lecteur vidéo intégré** : ouvre le lecteur officiel WaveWatch (`https://wwembed.wavewatch.bond/...`) dans une WebView plein écran avec possibilité d'ouvrir aussi la page dans le navigateur externe.
- **Mode hors-ligne / résilience** : en cas d'indisponibilité ou de changement d'endpoint API côté WaveWatch, l'application bascule proprement sur le catalogue intégré tout en affichant un indicateur discret.

## Prérequis & Lancement

1. Installer le SDK Flutter : https://docs.flutter.dev/get-started/install/windows
2. Générer les fichiers de plateforme (Android/iOS) si nécessaire :
   ```bash
   flutter create . --project-name waveflix
   ```
   *(Conservez `lib/` et `pubspec.yaml` existants.)*
3. Installer les dépendances :
   ```bash
   flutter pub get
   ```
4. Lancer l'application :
   ```bash
   flutter run
   ```

## Configuration Android (`AndroidManifest.xml`)
Assurez-vous d'avoir la permission Internet dans `android/app/src/main/AndroidManifest.xml` :
```xml
<uses-permission android:name="android.permission.INTERNET" />
```

## Architecture
```
lib/
├── main.dart
├── core/
│   ├── config/api_config.dart
│   ├── theme/app_theme.dart
│   └── utils/responsive.dart
├── models/
│   ├── media_item.dart
│   └── episode.dart
├── services/
│   ├── wavewatch_api_service.dart
│   ├── my_list_service.dart
│   └── seed_catalog.dart
├── providers/
│   └── app_state.dart
├── widgets/
│   ├── hero_banner.dart
│   ├── media_carousel.dart
│   ├── media_card.dart
│   ├── category_chips.dart
│   ├── continue_watching_row.dart
│   └── shimmer_loader.dart
└── screens/
    ├── home_shell.dart
    ├── home_screen.dart
    ├── catalog_screen.dart
    ├── search_screen.dart
    ├── my_list_screen.dart
    ├── detail_screen.dart
    └── player_screen.dart
```

## Personnalisation des endpoints API
Les URLs de `wavewatch.bond` sont centralisées dans `lib/core/config/api_config.dart`. Vous pouvez facilement adapter les chemins d'endpoints si WaveWatch fait évoluer son API publique.

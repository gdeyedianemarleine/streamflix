# VYBE — Documentation Technique API REST v1 & Exploitation Production

> **Service** : `vybe-backend` (compatible routes historiques `waveflix-backend`)  
> **Version API** : `v1` (`/api/v1`)  
> **Devise officielle** : Franc CFA (`XOF` / `FCFA`)  
> **Base de données** : PostgreSQL 15+ (`backend/schema.sql` — 22 entités)

---

## 1. Conventions Générales

- **Base URL** : `https://api.vybe.ci/api/v1` (local : `http://localhost:3001/api/v1`)
- **Format** : `application/json; charset=utf-8`
- **Authentification** : `Authorization: Bearer <access_token_jwt>` (sauf endpoints publics)
- **Identifiants** : UUID v4 (`gen_random_uuid()`) pour toutes les ressources persistées
- **Horodatage** : ISO 8601 UTC (`TIMESTAMPTZ`)
- **Pagination standard** : `?page=1&limit=20` (ou curseur `?cursor=...&limit=20`)
- **Codes HTTP** : `200 OK`, `201 Created`, `204 No Content`, `400 Bad Request`, `401 Unauthorized`, `403 Forbidden`, `404 Not Found`, `409 Conflict`, `429 Too Many Requests`, `500/502/503 Server Error`

> **Compatibilité descendante** : Les routes historiques `/health`, `/api/routes/*` et `/payments/geniuspay/*` restent 100 % actives pour les builds mobiles existants.

---

## 2. Référentiel Complet des Endpoints REST `/api/v1`

### 2.1 Santé & Routage Intelligent

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/health` | Public | État du service API v1, configuration GeniusPay et snapshot des routes |
| `GET` | `/api/v1/routes/best?type=stream\|catalog` | Public | Sélectionne le meilleur miroir/CDN selon latence et circuit-breaker |
| `GET` | `/api/routes/health?type=all\|stream\|catalog&refresh=true` | Public | Santé détaillée de tous les pools catalogue et streaming (legacy) |
| `POST` | `/api/routes/report` | Public / Client | Signale une erreur sur une route pour déclencher le cooldown (legacy) |

### 2.2 Authentification (`Auth`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/auth/register` | Public | Inscription par email/téléphone + mot de passe (hash Argon2id/bcrypt) |
| `POST` | `/api/v1/auth/login` | Public | Connexion, retourne `accessToken` (15 min) et `refreshToken` (30 j) |
| `POST` | `/api/v1/auth/refresh` | Public | Rotation du couple `accessToken` / `refreshToken` |
| `POST` | `/api/v1/auth/logout` | Authentifié | Révoque la session / le `refreshToken` courant |
| `POST` | `/api/v1/auth/forgot-password` | Public | Envoie un lien/OTP de réinitialisation sécurisé |
| `POST` | `/api/v1/auth/reset-password` | Public | Valide le jeton OTP et met à jour le mot de passe |
| `GET` | `/api/v1/auth/me` | Authentifié | Profil compte, rôle RBAC et abonnement actif |

### 2.3 Profils Utilisateur (`Profiles`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/profiles` | Authentifié | Liste les profils rattachés au compte (jusqu'à la limite du plan) |
| `POST` | `/api/v1/profiles` | Authentifié | Crée un profil (standard ou Kids avec classification `TP`/`7+`) |
| `PATCH` | `/api/v1/profiles/:profileId` | Authentifié | Modifie nom, avatar, langue, qualité par défaut, autoplay |
| `DELETE` | `/api/v1/profiles/:profileId` | Authentifié | Supprime un profil secondaire |
| `POST` | `/api/v1/profiles/:profileId/verify-pin` | Authentifié | Vérifie le code PIN parental d'un profil protégé |

### 2.4 Accueil & Éditorial (`Home`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/home` | Public / Auth | Hero banner, tendances, nouveautés, chaînes en direct et rails personnalisés |
| `GET` | `/api/v1/home/rows` | Public / Auth | Liste paginée des collections éditoriales (`playlists` où `is_editorial = true`) |
| `GET` | `/api/v1/home/genres` | Public | Liste ordonnée des genres actifs (`genres`) |

### 2.5 Catalogue & Contenus (`Contents`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/contents` | Public | Catalogue filtrable (`type`, `genre`, `year`, `country`, `isOriginal`, `sort`) |
| `GET` | `/api/v1/contents/:contentId` | Public | Fiche complète d'un film/série (genres, cast, médias, bande-annonce) |
| `GET` | `/api/v1/contents/:contentId/seasons` | Public | Liste des saisons et épisodes publiés d'une série |
| `GET` | `/api/v1/contents/:contentId/related` | Public | Recommandations similaires par genre et créateur |
| `GET` | `/api/v1/episodes/:episodeId` | Public | Détails d'un épisode (marqueurs intro/crédits, durée, vignette) |

### 2.6 Recherche (`Search`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/search?q=...&type=...` | Public | Recherche plein-texte & trigrammes (`pg_trgm`) sur titres, acteurs, genres |
| `GET` | `/api/v1/search/suggestions?q=...` | Public | Autocomplétion rapide (< 100 ms) |
| `GET` | `/api/v1/search/trending` | Public | Requêtes et titres les plus recherchés |

### 2.7 Direct & TV (`Live`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/live/channels` | Public | Liste des chaînes live / FAST filtrables par catégorie et pays |
| `GET` | `/api/v1/live/channels/:channelId` | Public | Détails d'une chaîne et grille EPG (`epg_metadata`) |
| `GET` | `/api/v1/live/channels/:channelId/stream` | Authentifié | Retourne l'URL HLS signée (principale + secours) selon le droit d'accès |

### 2.8 Lecteur & Streaming (`Player`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/player/stream/:contentId` | Authentifié | Résout le manifeste HLS/DASH, pistes audio/sous-titres et pubs AVOD éventuelles |
| `GET` | `/api/v1/player/episode/:episodeId` | Authentifié | Résout le flux d'un épisode + lien vers l'épisode suivant |
| `POST` | `/api/v1/player/heartbeat` | Authentifié | Contrôle la limite d'écrans simultanés et collecte la télémétrie QoE |
| `GET` | `/api/v1/routes/best?type=stream` | Public | Meilleure route streaming via Smart Route Engine |

### 2.9 Progression & Historique (`Progress`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/progress/continue-watching` | Authentifié | Contenus en cours de lecture du profil actif (`completed = false`) |
| `PUT` | `/api/v1/progress/:contentId` | Authentifié | Sauvegarde la position (`positionSeconds`, `durationSeconds`, `episodeId`) |
| `GET` | `/api/v1/progress/history` | Authentifié | Historique complet de visionnage paginé |
| `DELETE` | `/api/v1/progress/:contentId` | Authentifié | Retire un élément de « Reprendre la lecture » |

### 2.10 Bibliothèque & Favoris (`Library`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/library/favorites` | Authentifié | Ma Liste (favoris) du profil courant |
| `POST` | `/api/v1/library/favorites` | Authentifié | Ajoute un `contentId` aux favoris |
| `DELETE` | `/api/v1/library/favorites/:contentId` | Authentifié | Retire un `contentId` des favoris |
| `GET` | `/api/v1/library/playlists` | Authentifié | Playlists personnelles du profil |
| `POST` | `/api/v1/library/playlists` | Authentifié | Crée une playlist personnelle |
| `PATCH` | `/api/v1/library/playlists/:playlistId` | Authentifié | Met à jour titre, visibilité ou items |
| `DELETE` | `/api/v1/library/playlists/:playlistId` | Authentifié | Supprime une playlist personnelle |

### 2.11 Téléchargements Hors-Ligne (`Downloads`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/downloads/entitlements` | Authentifié | Quota d'appareils/téléchargements autorisés selon le plan actif |
| `POST` | `/api/v1/downloads/authorize` | Authentifié | Génère une URL MP4/HLS chiffrée temporaire et une licence hors-ligne (7–30 j) |
| `POST` | `/api/v1/downloads/renew` | Authentifié | Renouvelle une licence hors-ligne expirée si l'abonnement est toujours actif |
| `DELETE` | `/api/v1/downloads/:downloadId` | Authentifié | Libère un slot de téléchargement sur l'appareil |

### 2.12 Forfaits & Abonnements (`Plans`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/subscription-plans` | Public | Tarifs officiels FCFA (`500` / `1000` / `1500` XOF) & moyens de paiement supportés |
| `GET` | `/api/v1/subscriptions/current` | Authentifié | Abonnement actif de l'utilisateur et date de renouvellement |
| `POST` | `/api/v1/subscriptions/cancel` | Authentifié | Désactive le renouvellement automatique en fin de période |
| `GET` | `/api/v1/subscriptions/invoices` | Authentifié | Historique des transactions réussies et reçus |

**Grille officielle VYBE (`XOF` / `FCFA`)** :
- **Essentiel** (`essentiel`) : **500 FCFA / mois** — 1 écran, HD 720p, Mobile & Web
- **Famille** (`famille`) : **1 000 FCFA / mois** — 3 écrans, Full HD 1080p, profils Kids, téléchargements hors-ligne
- **Premium** (`premium`) : **1 500 FCFA / mois** — 5 écrans, 4K Ultra HD + HDR, sans publicité, accès avant-premières & téléchargements illimités

**Moyens de paiement supportés** : Orange Money, MTN MoMo, Wave, Visa, Mastercard (via GeniusPay LIVE).

### 2.13 Paiements & GeniusPay (`Payments`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `POST` | `/payments/geniuspay/checkout` | Auth / Client | Initialise une transaction GeniusPay en `XOF` et retourne l'URL de paiement |
| `GET` | `/payments/geniuspay/status/:reference` | Auth / Client | Vérifie le statut en temps réel d'une transaction GeniusPay |
| `POST` | `/payments/geniuspay/webhook` | Webhook HMAC | Reçoit les événements signés HMAC-SHA256 (`payment.succeeded`, `payment.failed`) |
| `POST` | `/api/v1/payments/geniuspay/checkout` | Authentifié | Alias versionné v1 de l'initialisation de checkout |
| `GET` | `/api/v1/payments/geniuspay/status/:reference` | Authentifié | Alias versionné v1 de vérification de statut |

### 2.14 Espace Créateurs (`Creators`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/creators/apply` | Authentifié | Soumet une demande d'ouverture de studio créateur |
| `GET` | `/api/v1/creators/me` | `creator` | Tableau de bord créateur (vues, revenus estimés, statut de vérification) |
| `POST` | `/api/v1/creators/contents` | `creator` | Soumet un contenu (`draft` → `in_review`) et ses métadonnées |
| `POST` | `/api/v1/creators/contents/:contentId/upload-url` | `creator` | Génère une URL pré-signée S3/R2 pour téléverser la source vidéo |
| `GET` | `/api/v1/creators/licenses` | `creator` | Consulte les contrats de licence et taux de redevances |

### 2.15 Signalements & Modération (`Reports`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/reports` | Public / Auth | Soumet un signalement `{ contentId, reason, details, reporterEmail }` (`201 Created`) |
| `GET` | `/api/v1/reports` | `moderator`+ | Liste les signalements soumis pour traitement de modération |
| `PATCH` | `/api/v1/reports/:reportId` | `moderator`+ | Met à jour le statut (`in_review`, `resolved`, `dismissed`) + note de résolution |

### 2.16 Administration (`Admin`)

| Méthode | Endpoint | Accès | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/admin/overview` | `admin`+ | KPIs plateforme (abonnés actifs, MRR XOF, erreurs streaming, file modération) |
| `GET` | `/api/v1/admin/users` | `admin`+ | Recherche et gestion des comptes utilisateurs |
| `PATCH` | `/api/v1/admin/users/:userId/role` | `super_admin` | Attribution/révocation de rôles RBAC (journalisé dans `audit_logs`) |
| `POST` | `/api/v1/admin/contents/:contentId/publish` | `admin`+ | Valide et publie un contenu dans le catalogue |
| `CRUD` | `/api/v1/admin/channels` | `admin`+ | Gestion des chaînes Live / FAST et métadonnées EPG |
| `CRUD` | `/api/v1/admin/advertisements` | `admin`+ | Gestion des campagnes publicitaires AVOD |
| `CRUD` | `/api/v1/admin/licenses` | `admin`+ | Gestion des fenêtres de droits et territoires |
| `GET` | `/api/v1/admin/audit-logs` | `super_admin` | Consultation immuable du journal d'audit sécurité |

---

## 3. Checklist Sécurité & RBAC

### 3.1 Matrice des Rôles (RBAC)

| Rôle | Portée & Privilèges |
| :--- | :--- |
| `user` | Lecture catalogue, profils, favoris, historique, abonnements, soumission de signalements |
| `creator` | Privilèges `user` + soumission de contenus, upload médias, suivi licences & revenus |
| `moderator` | Privilèges `user` + file `reports`, masquage d'urgence d'un contenu signalé |
| `admin` | Gestion catalogue, chaînes, campagnes pub, utilisateurs (hors promotion `super_admin`) |
| `super_admin` | Contrôle total plateforme, gestion rôles RBAC, accès `audit_logs` et paramètres sensibles. **Compte Super Admin principal** : `lebest2ondon@gmail.com` (MFA obligatoire, aucune suppression possible via API publique) |

### 3.2 Checklist de Durcissement Production

- [ ] **HTTPS / TLS 1.3 obligatoire** : redirection HTTP → HTTPS au reverse-proxy / CDN, en-tête `Strict-Transport-Security: max-age=31536000; includeSubDomains; preload`.
- [ ] **Rotation des jetons JWT** :
  - `accessToken` signé RS256/EdDSA, durée de vie courte (`15m`).
  - `refreshToken` opaque ou JWT rotatif (`30d`), stocké hashé (SHA-256) en base avec détection de réutilisation (révocation de toute la famille de tokens en cas de vol).
  - Rotation périodique des clés de signature via JWKS (`kid`).
- [ ] **Vérification HMAC des Webhooks GeniusPay** :
  - Capture obligatoire du corps brut (`req.rawBody`) avant parsing JSON.
  - Calcul `HMAC-SHA256` avec `GENIUSPAY_WEBHOOK_SECRET` et comparaison à temps constant (`crypto.timingSafeEqual`).
  - Rejet systématique (`401`) de toute signature absente ou invalide ; idempotence sur `transactions.reference`.
- [ ] **Rate Limiting & Anti-Abus** :
  - Global API : `120 req/min/IP`
  - Auth (`/auth/login`, `/auth/forgot-password`) : `5 req/min/IP` + verrouillage progressif
  - Checkout & Signalements (`/payments/*`, `POST /api/v1/reports`) : `10 req/min/IP`
  - En-têtes `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `Retry-After`.
- [ ] **Protection des Secrets** :
  - Aucune clé API, secret webhook ou mot de passe commité dans Git.
  - Injection exclusive via variables d'environnement / coffre-fort cloud (Render Secret Env, Railway Variables, Vault/KMS).
- [ ] **Validation & Journalisation** :
  - Validation stricte des entrées (types, bornes, enums), requêtes SQL 100 % paramétrées.
  - Toutes les actions `admin` / `super_admin` (notamment `lebest2ondon@gmail.com`) enregistrées dans `audit_logs` (acteur, IP, `before_state`, `after_state`).

---

## 4. Runbook Sauvegarde & Restauration (Backup & Restore)

### 4.1 Objectifs RPO / RTO

- **RPO (perte maximale de données)** : ≤ 15 minutes (archivage WAL continu / PITR) ; snapshots complets quotidiens à `02:00 UTC`.
- **RTO (temps maximal de reprise)** : ≤ 30 minutes pour la base PostgreSQL ; ≤ 15 minutes pour bascule CDN/objet.
- **Rétention** : 7 sauvegardes journalières, 4 hebdomadaires, 12 mensuelles (chiffrées AES-256 / SSE-KMS).

### 4.2 Sauvegarde PostgreSQL (`pg_dump`)

```bash
# Export logique compressé au format custom (-Fc), cohérent et restaurable sélectivement
export TIMESTAMP=$(date -u +"%Y%m%dT%H%M%SZ")
export BACKUP_FILE="vybe_pg_${TIMESTAMP}.dump"

pg_dump \
  --format=custom \
  --compress=9 \
  --no-owner \
  --no-privileges \
  --dbname="$DATABASE_URL" \
  --file="/backups/${BACKUP_FILE}"

# Calcul d'empreinte et transfert vers le bucket de sauvegarde hors-site (S3 / R2)
sha256sum "/backups/${BACKUP_FILE}" > "/backups/${BACKUP_FILE}.sha256"
aws s3 cp "/backups/${BACKUP_FILE}" "s3://vybe-backups-prod/postgres/${BACKUP_FILE}" --sse AES256
aws s3 cp "/backups/${BACKUP_FILE}.sha256" "s3://vybe-backups-prod/postgres/${BACKUP_FILE}.sha256" --sse AES256
```

### 4.3 Restauration PostgreSQL (`pg_restore`)

```bash
# 1. Télécharger et vérifier l'intégrité de l'archive
aws s3 cp "s3://vybe-backups-prod/postgres/${BACKUP_FILE}" "/tmp/${BACKUP_FILE}"
aws s3 cp "s3://vybe-backups-prod/postgres/${BACKUP_FILE}.sha256" "/tmp/${BACKUP_FILE}.sha256"
(cd /tmp && sha256sum -c "${BACKUP_FILE}.sha256")

# 2. Restaurer sur une base cible propre (test de drill mensuel sur staging recommandé)
createdb vybe_restore_target
pg_restore \
  --verbose \
  --clean \
  --if-exists \
  --no-owner \
  --no-privileges \
  --jobs=4 \
  --dbname="$TARGET_DATABASE_URL" \
  "/tmp/${BACKUP_FILE}"

# 3. Vérification post-restauration
psql "$TARGET_DATABASE_URL" -c "SELECT count(*) AS users FROM users; SELECT count(*) AS tx FROM transactions;"
```

### 4.4 Réplication du Stockage Objet (Médias HLS, Affiches, Sous-titres)

- **Bucket primaire** : Cloudflare R2 / AWS S3 (`eu-west-1` ou `af-south-1`) avec **Versioning activé** et **Object Lock** (protection anti-ransomware sur les masters).
- **Réplication inter-régions (CRR)** : règle asynchrone automatique vers un bucket secondaire dans une région distincte (ex. `eu-central-1`), avec règle de cycle de vie (archives masters vers Glacier/Infrequent Access après 90 jours).
- **Synchronisation de secours manuelle / multi-cloud (`rclone`)** :

```bash
rclone sync r2-prod:vybe-media-primary s3-dr:vybe-media-replica \
  --transfers 16 \
  --checkers 32 \
  --fast-list \
  --checksum
```

---

## 5. Guide de Déploiement (Render / Railway / Docker)

### 5.1 Variables d'Environnement Requises

| Variable | Obligatoire | Exemple / Description |
| :--- | :--- | :--- |
| `PORT` | Non | `3001` (injecté automatiquement par Render/Railway) |
| `DATABASE_URL` | Recommandé (prod) | `postgres://user:pass@host:5432/vybe?sslmode=require` |
| `GENIUSPAY_BASE_URL` | Non | `https://geniuspay.ci/api/v1/merchant` |
| `GENIUSPAY_API_KEY` | Oui (paiements) | Clé API marchande GeniusPay (via secrets) |
| `GENIUSPAY_API_SECRET` | Oui (paiements) | Secret API marchand GeniusPay (via secrets) |
| `GENIUSPAY_WEBHOOK_SECRET` | Oui (webhooks) | Secret HMAC-SHA256 configuré dans GeniusPay |
| `CATALOG_ROUTES` | Non | Liste CSV d'URLs miroirs catalogue |
| `STREAM_ROUTES` | Non | Liste CSV d'URLs miroirs streaming |
| `ROUTE_PROBE_TIMEOUT_MS` | Non | `2500` |
| `ROUTE_COOLDOWN_MS` | Non | `45000` |

### 5.2 Déploiement sur Render

Le dépôt inclut déjà [`backend/render.yaml`](../render.yaml) :

1. Connecter le dépôt GitHub dans **Render Dashboard → Blueprints** et sélectionner `backend/render.yaml`.
2. Provisionner une base **Render PostgreSQL** puis appliquer le schéma :
   ```bash
   psql "$DATABASE_URL" -f backend/schema.sql
   ```
3. Renseigner les secrets (`sync: false`) dans l'onglet **Environment** : `GENIUSPAY_API_KEY`, `GENIUSPAY_API_SECRET`, `GENIUSPAY_WEBHOOK_SECRET`, `DATABASE_URL`.
4. Vérifier le health check sur `/health` et `/api/v1/health`.

### 5.3 Déploiement sur Railway

1. Créer un projet Railway, ajouter un service **PostgreSQL** et un service **GitHub Repo**.
2. Configurer **Root Directory** = `backend`, **Build Command** = `npm install --omit=dev`, **Start Command** = `npm start`, **Healthcheck Path** = `/api/v1/health`.
3. Injecter les variables d'environnement (`DATABASE_URL` lié au plugin Postgres + clés GeniusPay).
4. Exécuter la migration initiale :
   ```bash
   railway run psql "$DATABASE_URL" -f schema.sql
   ```

### 5.4 Déploiement avec Docker

Le dépôt inclut [`backend/Dockerfile`](../Dockerfile) (basé sur `node:20-alpine`).

```bash
# Construction de l'image
docker build -t vybe-backend:v1 ./backend

# Exécution locale ou serveur (sans secrets en dur)
docker run -d \
  --name vybe-backend \
  --restart unless-stopped \
  -p 3001:3001 \
  --env-file ./backend/.env \
  vybe-backend:v1

# Vérification rapide
curl -s http://localhost:3001/api/v1/health
```

**Exemple `docker-compose.yml` (API + PostgreSQL 16)** :

```yaml
services:
  postgres:
    image: postgres:16-alpine
    restart: unless-stopped
    environment:
      POSTGRES_DB: vybe
      POSTGRES_USER: vybe
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - vybe_pgdata:/var/lib/postgresql/data
      - ./backend/schema.sql:/docker-entrypoint-initdb.d/01_schema.sql:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U vybe -d vybe"]
      interval: 10s
      timeout: 5s
      retries: 5

  api:
    build: ./backend
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
    ports:
      - "3001:3001"
    env_file:
      - ./backend/.env
    environment:
      PORT: 3001
      DATABASE_URL: postgres://vybe:${POSTGRES_PASSWORD}@postgres:5432/vybe

volumes:
  vybe_pgdata:
```

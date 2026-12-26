# Backend sécurisé GeniusPay (WaveFlix)

> **Sécurité critique** : ne placez **jamais** `GENIUSPAY_API_SECRET` ou `GENIUSPAY_WEBHOOK_SECRET` dans l'application Flutter ou dans un dépôt GitHub public.

## Variables d'environnement serveur requises
Configurez ces variables dans votre hébergeur backend (Vercel, Railway, Render, etc.) — voir `.env.example` à la racine du dépôt :
- `GENIUSPAY_API_KEY` (clé publique)
- `GENIUSPAY_API_SECRET` (clé secrète — serveur uniquement)
- `GENIUSPAY_WEBHOOK_SECRET` (secret de signature webhook — serveur uniquement)
- `GENIUSPAY_MODE=live`
- `GENIUSPAY_BASE_URL=https://geniuspay.ci/api/v1/merchant`

## Endpoints attendus par `lib/services/geniuspay_service.dart`
1. `POST /payments/geniuspay/checkout`
   - Corps JSON : `{ plan_id, plan_name, amount, currency: "XOF", billing_cycle, customer_email }`
   - Doit appeler `GENIUSPAY_BASE_URL` avec les en-têtes d'authentification GeniusPay côté serveur et retourner `{ data: { reference, payment_url, status } }`.
2. `GET /payments/geniuspay/status/:reference`
   - Vérifie le statut réel de la transaction auprès de GeniusPay et retourne `{ data: { status } }`.
3. `POST /payments/geniuspay/webhook`
   - Vérifie la signature HMAC avec `GENIUSPAY_WEBHOOK_SECRET` avant d'activer/renouveler un abonnement en base de données.

## Compilation de l'APK Flutter avec votre backend
```bash
flutter build apk --release --dart-define=PAYMENTS_BACKEND_URL=https://votre-backend.com
```
*(Dans GitHub Actions, ajoutez `PAYMENTS_BACKEND_URL` comme Secret de dépôt si vous souhaitez le passer automatiquement au build.)*

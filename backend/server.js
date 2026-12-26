'use strict';

const crypto = require('crypto');
const express = require('express');
const { SmartRouteEngine } = require('./route_engine');

const app = express();
const PORT = Number(process.env.PORT || 3001);
const routeEngine = new SmartRouteEngine();

const GENIUSPAY_BASE_URL = (
  process.env.GENIUSPAY_BASE_URL || 'https://geniuspay.ci/api/v1/merchant'
).replace(/\/+$/, '');
const GENIUSPAY_API_KEY = process.env.GENIUSPAY_API_KEY || '';
const GENIUSPAY_API_SECRET = process.env.GENIUSPAY_API_SECRET || '';
const GENIUSPAY_WEBHOOK_SECRET = process.env.GENIUSPAY_WEBHOOK_SECRET || '';

// Tarifs officiels WaveFlix en FCFA (XOF)
const PLAN_AMOUNTS_XOF = {
  essentiel: 500,
  essentiel_pub: 500,
  standard: 500,
  famille: 1000,
  premium: 1500,
};

// Conserve le corps brut pour vérifier la signature HMAC du webhook GeniusPay.
app.use(
  express.json({
    verify: (req, _res, buf) => {
      req.rawBody = buf;
    },
  }),
);

function buildGeniusPayHeaders() {
  return {
    'Content-Type': 'application/json',
    Accept: 'application/json',
    'X-API-Key': GENIUSPAY_API_KEY,
    'X-API-Secret': GENIUSPAY_API_SECRET,
  };
}

function isGeniusPayConfigured() {
  return Boolean(GENIUSPAY_API_KEY && GENIUSPAY_API_SECRET);
}

app.get('/health', (_req, res) => {
  res.json({
    status: 'ok',
    service: 'waveflix-backend',
    configured: isGeniusPayConfigured(),
    routes: routeEngine.getHealthSnapshot('all'),
  });
});

/**
 * Retourne l'état de santé et la latence de toutes les routes catalogue & streaming.
 * GET /api/routes/health
 */
app.get('/api/routes/health', async (req, res) => {
  const type = String(req.query.type || 'all');
  if (req.query.refresh === 'true') {
    await routeEngine.probePool(type === 'catalog' ? 'catalog' : 'stream');
  }
  res.json({
    status: 'ok',
    routes: routeEngine.getHealthSnapshot(type),
  });
});

/**
 * Sélectionne automatiquement la meilleure route (latence minimale & sans erreur).
 * GET /api/routes/best?type=stream|catalog
 */
app.get('/api/routes/best', async (req, res) => {
  const type = req.query.type === 'catalog' ? 'catalog' : 'stream';
  const result = await routeEngine.selectBestRoute(type);
  res.json(result);
});

/**
 * Permet à l'application Flutter de signaler une lenteur/erreur pour basculer
 * automatiquement vers un miroir plus rapide.
 * POST /api/routes/report
 */
app.post('/api/routes/report', (req, res) => {
  const { url, type = 'stream' } = req.body || {};
  const updated = routeEngine.reportFailure(String(url || ''), type);
  if (!updated) {
    return res.status(404).json({ error: 'Route inconnue.' });
  }
  return res.json({ status: 'recorded', route: updated });
});

/**
 * Initialise un paiement GeniusPay LIVE.
 * POST /payments/geniuspay/checkout
 */
app.post('/payments/geniuspay/checkout', async (req, res) => {
  try {
    if (!isGeniusPayConfigured()) {
      return res.status(503).json({
        error:
          'GeniusPay non configuré. Définissez GENIUSPAY_API_KEY et GENIUSPAY_API_SECRET.',
      });
    }

    const {
      planId = 'essentiel',
      amount,
      currency = 'XOF',
      customerEmail,
      customerName,
      customerPhone,
      description,
      returnUrl,
      cancelUrl,
    } = req.body || {};

    const defaultPlanAmount = PLAN_AMOUNTS_XOF[planId] ?? 500;
    const resolvedAmount =
      amount !== undefined && amount !== null ? Number(amount) : defaultPlanAmount;

    if (!Number.isFinite(resolvedAmount) || resolvedAmount < 100) {
      return res.status(400).json({
        error: 'Montant invalide. Le montant doit être un nombre >= 100 XOF.',
      });
    }

    const reference = `WF-${Date.now()}-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;

    const payload = {
      reference,
      amount: Math.round(resolvedAmount),
      currency: String(currency).toUpperCase(),
      description: description || `Abonnement WaveFlix (${planId})`,
      customer: {
        email: customerEmail || undefined,
        name: customerName || undefined,
        phone: customerPhone || undefined,
      },
      return_url: returnUrl || undefined,
      cancel_url: cancelUrl || undefined,
      metadata: {
        planId,
        app: 'WaveFlix',
      },
    };

    const response = await fetch(`${GENIUSPAY_BASE_URL}/payments`, {
      method: 'POST',
      headers: buildGeniusPayHeaders(),
      body: JSON.stringify(payload),
    });

    const data = await response.json().catch(() => ({}));
    return res.status(response.status).json({
      reference,
      planId,
      amount: Math.round(resolvedAmount),
      currency: payload.currency,
      ...data,
    });
  } catch (err) {
    console.error('[GeniusPay Checkout Error]', err.message);
    return res.status(502).json({
      error: 'Erreur de communication avec GeniusPay.',
    });
  }
});

/**
 * Vérifie le statut d'une transaction GeniusPay par référence.
 * GET /payments/geniuspay/status/:reference
 */
app.get('/payments/geniuspay/status/:reference', async (req, res) => {
  try {
    if (!isGeniusPayConfigured()) {
      return res.status(503).json({
        error:
          'GeniusPay non configuré. Définissez GENIUSPAY_API_KEY et GENIUSPAY_API_SECRET.',
      });
    }

    const reference = String(req.params.reference || '').trim();
    if (!reference) {
      return res.status(400).json({ error: 'Référence de paiement requise.' });
    }

    const response = await fetch(
      `${GENIUSPAY_BASE_URL}/payments/${encodeURIComponent(reference)}`,
      {
        method: 'GET',
        headers: buildGeniusPayHeaders(),
      },
    );

    const data = await response.json().catch(() => ({}));
    return res.status(response.status).json(data);
  } catch (err) {
    console.error('[GeniusPay Status Error]', err.message);
    return res.status(502).json({
      error: 'Impossible de vérifier le statut auprès de GeniusPay.',
    });
  }
});

/**
 * Reçoit et vérifie les notifications Webhook signées HMAC-SHA256.
 * POST /payments/geniuspay/webhook
 */
app.post('/payments/geniuspay/webhook', (req, res) => {
  if (!GENIUSPAY_WEBHOOK_SECRET) {
    return res.status(503).json({
      error: 'GENIUSPAY_WEBHOOK_SECRET non configuré sur le serveur.',
    });
  }

  const signatureHeader =
    req.get('x-geniuspay-signature') ||
    req.get('x-webhook-signature') ||
    req.get('x-signature') ||
    '';

  const providedSignature = signatureHeader.replace(/^sha256=/i, '').trim();
  const rawBody = req.rawBody || Buffer.from(JSON.stringify(req.body || {}));

  const expectedSignature = crypto
    .createHmac('sha256', GENIUSPAY_WEBHOOK_SECRET)
    .update(rawBody)
    .digest('hex');

  const expectedBuf = Buffer.from(expectedSignature, 'utf8');
  const providedBuf = Buffer.from(providedSignature, 'utf8');

  if (
    expectedBuf.length !== providedBuf.length ||
    !crypto.timingSafeEqual(expectedBuf, providedBuf)
  ) {
    return res.status(401).json({ error: 'Signature HMAC invalide.' });
  }

  const event = req.body || {};
  console.log('[GeniusPay Webhook Validé]', {
    event: event.event || event.type || 'unknown',
    reference: event.reference || event.data?.reference || null,
    status: event.status || event.data?.status || null,
  });

  return res.status(200).json({ received: true });
});

app.listen(PORT, () => {
  console.log(`WaveFlix GeniusPay proxy démarré sur le port ${PORT}`);
});

'use strict';

/**
 * Moteur intelligent de sélection de route WaveFlix (Smart Route Engine).
 * Mesure la latence réelle des routes catalogue & streaming, maintient un
 * circuit-breaker en cas d'erreurs répétées et sélectionne automatiquement
 * la route la plus rapide et la plus stable.
 */

const PROBE_TIMEOUT_MS = Number(process.env.ROUTE_PROBE_TIMEOUT_MS || 2500);
const COOLDOWN_MS = Number(process.env.ROUTE_COOLDOWN_MS || 45000);
const MAX_FAILURES_BEFORE_COOLDOWN = 2;

function parseEnvRoutes(envValue, defaults) {
  if (!envValue || !envValue.trim()) return defaults;
  return envValue
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean)
    .map((url, idx) => ({
      id: `custom-${idx + 1}`,
      name: `Route #${idx + 1}`,
      url: url.replace(/\/+$/, ''),
    }));
}

const DEFAULT_CATALOG_ROUTES = [
  {
    id: 'waveflix-primary-api',
    name: 'WaveFlix API Principale',
    url: 'https://wavewatch.bond/api',
  },
  {
    id: 'waveflix-open-cdn',
    name: 'WaveFlix CDN Open Media',
    url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample',
  },
];

const DEFAULT_STREAM_ROUTES = [
  {
    id: 'stream-cdn-gcp',
    name: 'WaveFlix CDN Global',
    url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample',
  },
  {
    id: 'stream-primary-mirror',
    name: 'WaveFlix Miroir Principal',
    url: 'https://wwembed.wavewatch.bond/api/v1/streaming',
  },
];

class SmartRouteEngine {
  constructor() {
    this.pools = {
      catalog: parseEnvRoutes(
        process.env.CATALOG_ROUTES,
        DEFAULT_CATALOG_ROUTES,
      ).map((r) => this._initState(r)),
      stream: parseEnvRoutes(
        process.env.STREAM_ROUTES,
        DEFAULT_STREAM_ROUTES,
      ).map((r) => this._initState(r)),
    };
  }

  _initState(route) {
    return {
      ...route,
      healthy: true,
      latencyMs: null,
      failures: 0,
      lastCheckedAt: null,
      cooldownUntil: 0,
    };
  }

  async _probeRoute(route) {
    const start = Date.now();
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), PROBE_TIMEOUT_MS);

    try {
      const res = await fetch(route.url, {
        method: 'HEAD',
        signal: controller.signal,
      });
      const latencyMs = Date.now() - start;
      // 2xx-4xx means host is reachable quickly; 5xx counts as unhealthy.
      const reachable = res.status < 500;
      route.latencyMs = latencyMs;
      route.lastCheckedAt = new Date().toISOString();
      if (reachable) {
        route.healthy = true;
        route.failures = 0;
        route.cooldownUntil = 0;
      } else {
        this._recordFailureOnRoute(route);
      }
    } catch (_) {
      route.latencyMs = Date.now() - start;
      route.lastCheckedAt = new Date().toISOString();
      this._recordFailureOnRoute(route);
    } finally {
      clearTimeout(timer);
    }
    return route;
  }

  _recordFailureOnRoute(route) {
    route.failures += 1;
    route.healthy = false;
    if (route.failures >= MAX_FAILURES_BEFORE_COOLDOWN) {
      route.cooldownUntil = Date.now() + COOLDOWN_MS;
    }
  }

  _score(route) {
    const now = Date.now();
    const inCooldown = route.cooldownUntil > now;
    const baseLatency = route.latencyMs ?? 1200;
    const penalty = inCooldown ? 100000 : route.healthy ? 0 : 15000;
    return baseLatency + penalty + route.failures * 500;
  }

  async probePool(type = 'stream') {
    const pool = this.pools[type] || this.pools.stream;
    await Promise.all(pool.map((r) => this._probeRoute(r)));
    return this.getHealthSnapshot(type);
  }

  async selectBestRoute(type = 'stream') {
    const pool = this.pools[type] || this.pools.stream;
    const stale = pool.some(
      (r) => !r.lastCheckedAt || Date.now() - Date.parse(r.lastCheckedAt) > 60000,
    );
    if (stale) {
      await Promise.all(pool.map((r) => this._probeRoute(r)));
    }
    const sorted = [...pool].sort((a, b) => this._score(a) - this._score(b));
    return {
      type,
      best: sorted[0] || null,
      candidates: sorted.map((r) => ({ ...r, score: this._score(r) })),
    };
  }

  reportFailure(url, type = 'stream') {
    const pool = this.pools[type] || this.pools.stream;
    const target = pool.find(
      (r) => r.url === url || (url && url.startsWith(r.url)),
    );
    if (!target) return null;
    this._recordFailureOnRoute(target);
    return target;
  }

  getHealthSnapshot(type = 'all') {
    if (type === 'all') {
      return {
        catalog: this.pools.catalog.map((r) => ({ ...r, score: this._score(r) })),
        stream: this.pools.stream.map((r) => ({ ...r, score: this._score(r) })),
      };
    }
    const pool = this.pools[type] || this.pools.stream;
    return pool.map((r) => ({ ...r, score: this._score(r) }));
  }
}

module.exports = { SmartRouteEngine };

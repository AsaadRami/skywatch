// SkyWatch OpenSky CORS proxy — Firebase Cloud Function (2nd gen).
//
// Why: OpenSky responds with a fixed
// `Access-Control-Allow-Origin: https://opensky-network.org`, so browsers on
// any other origin cannot read its responses. This function forwards the
// request server-side and re-emits it with `Access-Control-Allow-Origin: *`.
//
// Usage (matches FlightsConfig.webProxyUrlTemplate in the app):
//   GET https://openskyproxy-<hash>-uc.a.run.app/?url=<encoded OpenSky URL>
//
// Only opensky-network.org targets are proxied (not an open proxy).
// NOTE: the Cloudflare Workers version of this proxy
// (tools/opensky_proxy/worker.js) proved unusable in practice: OpenSky does
// not respond to Cloudflare egress (522 after ~20s) and the workers.dev
// subdomain IPs are unreachable from some networks. This function keeps the
// identical contract on Google egress.

const { onRequest } = require('firebase-functions/v2/https');

const ALLOWED_HOST = 'opensky-network.org';
const USER_AGENT = 'SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Accept, Content-Type',
  'Access-Control-Max-Age': '86400',
};

exports.openskyProxy = onRequest(
  { region: 'us-central1', timeoutSeconds: 60 },
  async (req, res) => {
    for (const [name, value] of Object.entries(CORS_HEADERS)) {
      res.set(name, value);
    }

    if (req.method === 'OPTIONS') {
      res.status(204).send('');
      return;
    }
    if (req.method !== 'GET') {
      sendJsonError(res, 405, 'Method not allowed');
      return;
    }

    const targetParam = req.query.url;
    if (!targetParam || typeof targetParam !== 'string') {
      sendJsonError(res, 400, 'Missing ?url=<encoded OpenSky URL>');
      return;
    }

    let target;
    try {
      target = new URL(targetParam);
    } catch {
      sendJsonError(res, 400, 'Invalid url parameter');
      return;
    }
    if (target.protocol !== 'https:' || target.hostname !== ALLOWED_HOST) {
      sendJsonError(res, 403, 'Only opensky-network.org targets are proxied');
      return;
    }

    try {
      const upstream = await fetch(target.toString(), {
        headers: {
          Accept: 'application/json',
          'User-Agent': USER_AGENT,
        },
      });
      const body = Buffer.from(await upstream.arrayBuffer());
      res.set(
        'Content-Type',
        upstream.headers.get('content-type') || 'application/json',
      );
      res.set('Cache-Control', 'public, max-age=30');
      res.status(upstream.status).send(body);
    } catch (err) {
      sendJsonError(res, 502, 'Upstream request failed');
    }
  },
);

function sendJsonError(res, status, message) {
  res.set('Content-Type', 'application/json');
  res.status(status).json({ error: message });
}

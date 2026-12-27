// SkyWatch OpenSky CORS proxy — Vercel Serverless Function.
//
// Why: OpenSky responds with a fixed
// `Access-Control-Allow-Origin: https://opensky-network.org`, so browsers on
// any other origin cannot read its API responses. This function forwards
// the request server-side and re-emits it with `Access-Control-Allow-Origin: *`.
//
// Usage (matches FlightsConfig.webProxyUrlTemplate in the app):
//   GET https://<your-vercel-domain>/api/proxy?url=<encoded OpenSky URL>
//
// Only opensky-network.org targets are proxied (not an open proxy).
// History: the Cloudflare Workers version (tools/opensky_proxy) proved
// unusable — OpenSky does not answer Cloudflare egress (HTTP 522) and the
// workers.dev subdomain IPs are unreachable from some networks.

const ALLOWED_HOST = 'opensky-network.org';
const USER_AGENT = 'SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Accept, Content-Type',
  'Access-Control-Max-Age': '86400',
};

export default async function handler(req, res) {
  for (const [name, value] of Object.entries(CORS_HEADERS)) {
    res.setHeader(name, value);
  }

  if (req.method === 'OPTIONS') {
    res.status(204).end('');
    return;
  }
  if (req.method !== 'GET') {
    sendJsonError(res, 405, 'Method not allowed');
    return;
  }

  const targetParam = req.query && req.query.url;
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
      signal: AbortSignal.timeout(20000),
    });
    const body = Buffer.from(await upstream.arrayBuffer());
    res.setHeader(
      'Content-Type',
      upstream.headers.get('content-type') || 'application/json',
    );
    res.setHeader('Cache-Control', 'public, max-age=30');
    res.status(upstream.status).send(body);
  } catch {
    sendJsonError(res, 502, 'Upstream request failed');
  }
}

function sendJsonError(res, status, message) {
  res.setHeader('Content-Type', 'application/json');
  res.status(status).send(JSON.stringify({ error: message }));
}

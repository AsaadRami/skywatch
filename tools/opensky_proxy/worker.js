// SkyWatch OpenSky CORS proxy — Cloudflare Worker
//
// Why: OpenSky responds with a fixed
// `Access-Control-Allow-Origin: https://opensky-network.org`, so browsers on
// any other origin cannot read its API responses. This Worker forwards the
// request server-side and re-emits it with `Access-Control-Allow-Origin: *`.
//
// Usage (matches FlightsConfig.webProxyUrlTemplate in the app):
//   GET https://<your-worker>.workers.dev/?url=<url-encoded OpenSky URL>
//
// Only opensky-network.org targets are proxied (not an open proxy).
// Deploy: paste into a Cloudflare Worker (Workers & Pages > Create Worker),
// or run `npx wrangler deploy` with this file. Free tier is sufficient.

const ALLOWED_HOST = 'opensky-network.org';
const USER_AGENT = 'SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Accept, Content-Type',
  'Access-Control-Max-Age': '86400',
};

export default {
  async fetch(request) {
    const requestUrl = new URL(request.url);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }
    if (request.method !== 'GET') {
      return jsonError(405, 'Method not allowed');
    }

    const targetParam = requestUrl.searchParams.get('url');
    if (!targetParam) {
      return jsonError(400, 'Missing ?url=<encoded OpenSky URL>');
    }

    let target;
    try {
      target = new URL(targetParam);
    } catch {
      return jsonError(400, 'Invalid url parameter');
    }
    if (target.protocol !== 'https:' || target.hostname !== ALLOWED_HOST) {
      return jsonError(403, 'Only opensky-network.org targets are proxied');
    }

    try {
      const upstream = await fetch(target.toString(), {
        headers: {
          Accept: 'application/json',
          'User-Agent': USER_AGENT,
        },
        // Good-citizen edge cache: our app also caches for 120s client-side.
        cf: { cacheTtl: 60, cacheEverything: true },
      });

      const headers = new Headers(CORS_HEADERS);
      headers.set(
        'Content-Type',
        upstream.headers.get('Content-Type') || 'application/json',
      );
      headers.set('Cache-Control', 'public, max-age=30');

      return new Response(upstream.body, {
        status: upstream.status,
        headers,
      });
    } catch (err) {
      return jsonError(502, 'Upstream request failed');
    }
  },
};

function jsonError(status, message) {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...CORS_HEADERS, 'Content-Type': 'application/json' },
  });
}

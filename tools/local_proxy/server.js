// SkyWatch OpenSky CORS proxy — LOCAL development server (Node.js).
//
// Why: OpenSky responds with a fixed
// `Access-Control-Allow-Origin: https://opensky-network.org`, so the Flutter
// web app running in Chrome (any localhost origin) cannot read its API
// responses directly. This server runs on your machine, forwards requests
// server-side, and re-emits them with a localhost-scoped CORS allowance.
//
// Start:  node tools/local_proxy/server.js        (listens on 127.0.0.1:3001)
// Proxy:  GET http://127.0.0.1:3001/opensky-proxy?url=<encoded OpenSky URL>
// Health: GET http://127.0.0.1:3001/health
// Diag:   GET http://127.0.0.1:3001/opensky-proxy/diag
//
// Only https://opensky-network.org targets are proxied (not an open proxy).
// Zero dependencies: Node >= 20 builtins only (global fetch).

import { createServer as createHttpServer } from 'node:http';
import { pathToFileURL } from 'node:url';

const ALLOWED_HOST = 'opensky-network.org';
const USER_AGENT = 'SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)';
const DEFAULT_TIMEOUT_MS = 20000;

const DIAG_CASES = {
  tiny:
    'https://opensky-network.org/api/states/all?lamin=29.9&lomin=30.9&lamax=30.1&lomax=31.1',
  egypt:
    'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36',
};

const LOCAL_ORIGIN = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

function timeoutMs() {
  // Read per-request so tests can shorten it via env.
  const parsed = Number(process.env.OPENSKY_TIMEOUT_MS);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : DEFAULT_TIMEOUT_MS;
}

/**
 * CORS headers for a request. Only localhost / 127.0.0.1 origins (any port)
 * are reflected; other origins get no ACAO (browsers block them), while
 * non-browser clients (curl) are unaffected.
 */
function corsHeaders(req) {
  const headers = {
    'Access-Control-Allow-Methods': 'GET, OPTIONS',
    'Access-Control-Allow-Headers': 'Accept, Content-Type',
    'Access-Control-Max-Age': '86400',
    Vary: 'Origin',
  };
  const origin = req.headers?.origin;
  if (typeof origin === 'string' && LOCAL_ORIGIN.test(origin)) {
    headers['Access-Control-Allow-Origin'] = origin;
  }
  return headers;
}

function sendJson(res, cors, status, payload) {
  res.writeHead(status, { ...cors, 'Content-Type': 'application/json' });
  res.end(JSON.stringify(payload));
}

async function probeUpstream(url, timeout) {
  const started = Date.now();
  try {
    const upstream = await fetch(url, {
      headers: { Accept: 'application/json', 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(timeout),
    });
    const text = await upstream.text();
    let time = null;
    let states = null;
    try {
      const json = JSON.parse(text);
      time = typeof json.time === 'number' ? json.time : null;
      states = Array.isArray(json.states) ? json.states.length : null;
    } catch {
      // Non-JSON body: surfaced via bodyStart only.
    }
    return {
      status: upstream.status,
      ms: Date.now() - started,
      time,
      states,
      bodyStart: text.slice(0, 120),
    };
  } catch (err) {
    return { error: String(err), ms: Date.now() - started };
  }
}

async function handleDiag(res, cors) {
  const timeout = Math.max(timeoutMs(), 25000);
  const [tiny, egypt] = await Promise.all([
    probeUpstream(DIAG_CASES.tiny, timeout),
    probeUpstream(DIAG_CASES.egypt, timeout),
  ]);
  const ok = (r) => r.status === 200 && typeof r.time === 'number';
  sendJson(res, cors, 200, {
    provider: 'local',
    tiny,
    egypt,
    suitable: ok(tiny) && ok(egypt),
  });
}

async function handleProxy(req, res, cors, url) {
  const targetParam = url.searchParams.get('url');
  if (!targetParam) {
    sendJson(res, cors, 400, { error: 'Missing ?url=<encoded OpenSky URL>' });
    return;
  }

  let target;
  try {
    target = new URL(targetParam);
  } catch {
    sendJson(res, cors, 400, { error: 'Invalid url parameter' });
    return;
  }
  if (target.protocol !== 'https:' || target.hostname !== ALLOWED_HOST) {
    sendJson(res, cors, 403, {
      error: 'Only opensky-network.org targets are proxied',
    });
    return;
  }

  try {
    const upstream = await fetch(target.toString(), {
      headers: { Accept: 'application/json', 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(timeoutMs()),
    });
    const body = Buffer.from(await upstream.arrayBuffer());
    const relayHeaders = { ...cors, 'Cache-Control': 'public, max-age=30' };
    // Forward OpenSky rate-limit headers so the app can honor Retry-After
    // (and operators can observe remaining quota in dev tools).
    for (const name of [
      'x-rate-limit-retry-after-seconds',
      'x-rate-limit-remaining',
    ]) {
      const value = upstream.headers.get(name);
      if (value) relayHeaders[name] = value;
    }
    relayHeaders['Content-Type'] =
      upstream.headers.get('content-type') || 'application/json';
    res.writeHead(upstream.status, relayHeaders);
    res.end(body);
  } catch {
    sendJson(res, cors, 502, { error: 'Upstream request failed' });
  }
}

export function createServer() {
  return createHttpServer(async (req, res) => {
    const cors = corsHeaders(req);
    const url = new URL(req.url || '/', 'http://localhost');

    if (req.method === 'OPTIONS') {
      res.writeHead(204, cors);
      res.end('');
      return;
    }
    if (req.method !== 'GET') {
      sendJson(res, cors, 405, { error: 'Method not allowed' });
      return;
    }

    if (url.pathname === '/health') {
      sendJson(res, cors, 200, {
        status: 'ok',
        service: 'skywatch-opensky-proxy-local',
      });
      return;
    }
    if (url.pathname === '/opensky-proxy' && url.searchParams.has('diag')) {
      await handleDiag(res, cors);
      return;
    }
    if (url.pathname === '/opensky-proxy/diag') {
      await handleDiag(res, cors);
      return;
    }
    if (url.pathname === '/opensky-proxy') {
      await handleProxy(req, res, cors, url);
      return;
    }

    sendJson(res, cors, 404, { error: 'Not found' });
  });
}

const isMain =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;

if (isMain) {
  const port = Number(process.env.PORT || 3001);
  const host = process.env.HOST || '127.0.0.1';
  createServer().listen(port, host, () => {
    console.log(`skywatch-opensky-proxy (local) listening on http://${host}:${port}`);
  });
}

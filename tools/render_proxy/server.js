// SkyWatch OpenSky CORS proxy — standard Node.js HTTP server (Render-ready).
//
// Why: OpenSky responds with a fixed
// `Access-Control-Allow-Origin: https://opensky-network.org`, so browsers on
// any other origin cannot read its API responses. This server forwards the
// request server-side and re-emits it with `Access-Control-Allow-Origin: *`.
//
// Routes:
//   GET /health                  -> { status: "ok", ... } (Render health check)
//   GET /api/proxy?url=<encoded> -> proxied OpenSky response (Flutter contract)
//   GET /api/diag                -> TEMPORARY egress diagnostic (tiny + Egypt
//                                   bbox probes to OpenSky with status/latency)
//
// Only opensky-network.org targets are proxied (not an open proxy).
// Zero dependencies: Node >= 20 builtins only (global fetch).
//
// History: Cloudflare Workers egress is tarpitted by OpenSky (HTTP 522), and
// its workers.dev IPs are unreachable from some networks. This server keeps
// the identical ?url= contract on portable Node hosting (Render free).

import { createServer as createHttpServer } from 'node:http';
import { pathToFileURL } from 'node:url';

const ALLOWED_HOST = 'opensky-network.org';
const USER_AGENT = 'SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Accept, Content-Type',
  'Access-Control-Max-Age': '86400',
};

const DIAG_CASES = {
  tiny:
    'https://opensky-network.org/api/states/all?lamin=29.9&lomin=30.9&lamax=30.1&lomax=31.1',
  egypt:
    'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36',
};

function timeoutMs() {
  // Read per-request so tests can shorten it via env.
  const parsed = Number(process.env.OPENSKY_TIMEOUT_MS);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : 20000;
}

function applyCors(res) {
  for (const [name, value] of Object.entries(CORS_HEADERS)) {
    res.setHeader(name, value);
  }
}

function sendJson(res, status, payload) {
  res.writeHead(status, { 'Content-Type': 'application/json' });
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
      time = json.time ?? null;
      states = Array.isArray(json.states) ? json.states.length : json.states;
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

async function handleProxy(req, res, url) {
  const targetParam = url.searchParams.get('url');
  if (!targetParam) {
    sendJson(res, 400, { error: 'Missing ?url=<encoded OpenSky URL>' });
    return;
  }

  let target;
  try {
    target = new URL(targetParam);
  } catch {
    sendJson(res, 400, { error: 'Invalid url parameter' });
    return;
  }
  if (target.protocol !== 'https:' || target.hostname !== ALLOWED_HOST) {
    sendJson(res, 403, { error: 'Only opensky-network.org targets are proxied' });
    return;
  }

  try {
    const upstream = await fetch(target.toString(), {
      headers: { Accept: 'application/json', 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(timeoutMs()),
    });
    const body = Buffer.from(await upstream.arrayBuffer());
    res.writeHead(upstream.status, {
      ...CORS_HEADERS,
      'Content-Type':
        upstream.headers.get('content-type') || 'application/json',
      'Cache-Control': 'public, max-age=30',
    });
    res.end(body);
  } catch {
    sendJson(res, 502, { error: 'Upstream request failed' });
  }
}

async function handleDiag(req, res) {
  const timeout = Math.max(timeoutMs(), 25000);
  const [tiny, egypt] = await Promise.all([
    probeUpstream(DIAG_CASES.tiny, timeout),
    probeUpstream(DIAG_CASES.egypt, timeout),
  ]);

  let egressIp = null;
  try {
    const ipRes = await fetch('https://api.ipify.org?format=json', {
      signal: AbortSignal.timeout(8000),
    });
    egressIp = (await ipRes.json()).ip || null;
  } catch {
    egressIp = null;
  }

  const ok = (r) => r.status === 200 && typeof r.time === 'number';
  sendJson(res, 200, {
    provider: 'render',
    egressIp,
    tiny,
    egypt,
    suitable: ok(tiny) && ok(egypt),
  });
}

export function createServer() {
  return createHttpServer(async (req, res) => {
    applyCors(res);

    const url = new URL(req.url || '/', 'http://localhost');

    if (req.method === 'OPTIONS') {
      res.writeHead(204);
      res.end('');
      return;
    }

    if (req.method !== 'GET') {
      sendJson(res, 405, { error: 'Method not allowed' });
      return;
    }

    if (url.pathname === '/health') {
      sendJson(res, 200, { status: 'ok', service: 'skywatch-opensky-proxy' });
      return;
    }
    if (url.pathname === '/api/proxy') {
      await handleProxy(req, res, url);
      return;
    }
    if (url.pathname === '/api/diag') {
      await handleDiag(req, res);
      return;
    }

    sendJson(res, 404, { error: 'Not found' });
  });
}

const isMain =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;

if (isMain) {
  const port = Number(process.env.PORT || 10000);
  createServer().listen(port, () => {
    console.log(`skywatch-opensky-proxy listening on port ${port}`);
  });
}

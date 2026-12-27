// Local verification for opensky-proxy.ts (Node 20+ with TS type stripping,
// or Deno): node netlify/edge-functions/opensky-proxy_test.mjs
// Mocks the upstream OpenSky fetch; no network required. Mocked results say
// nothing about real provider egress — use /opensky-proxy/diag after deploy.
import handler from './opensky-proxy.ts';

const realFetch = globalThis.fetch;
let upstreamCalls = 0;
let upstreamMode = 'ok'; // 'ok' | 'hang'

globalThis.fetch = async (url, init) => {
  upstreamCalls++;
  const u = String(url);
  if (u.includes('opensky-network.org')) {
    if (upstreamMode === 'hang') {
      return new Promise((_resolve, reject) => {
        init?.signal?.addEventListener('abort', () =>
          reject(new Error('aborted')),
        );
      });
    }
    return new Response(
      JSON.stringify({
        time: 1796487768,
        states: [
          ['abc123', 'EGY101', 'Egypt', null, null, 30.29, 27.16, 10668, false, 250, 128, null],
        ],
      }),
      { status: 200, headers: { 'Content-Type': 'application/json' } },
    );
  }
  if (u.includes('api.ipify.org')) {
    return new Response(JSON.stringify({ ip: '203.0.113.10' }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    });
  }
  return realFetch(url, init);
};

let failures = 0;
function check(name, cond, extra = '') {
  console.log(`${cond ? 'PASS' : 'FAIL'} ${name} ${extra}`);
  if (!cond) failures++;
}

const TARGET =
  'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36';

function proxyRequest(target) {
  return new Request(
    `http://localhost:8888/opensky-proxy?url=${encodeURIComponent(target)}`,
  );
}

// Valid proxied request
{
  const before = upstreamCalls;
  const res = await handler(proxyRequest(TARGET));
  const body = await res.json();
  check('valid proxy -> 200', res.status === 200, `status=${res.status}`);
  check('ACAO * present', res.headers.get('access-control-allow-origin') === '*');
  check('states proxied', body.time === 1796487768 && body.states[0][1] === 'EGY101');
  check('upstream called once', upstreamCalls === before + 1);
  check(
    'Cache-Control relayed',
    res.headers.get('cache-control') === 'public, max-age=30',
  );
}

// Missing url param
{
  const res = await handler(new Request('http://localhost/opensky-proxy'));
  check('missing url -> 400', res.status === 400, `status=${res.status}`);
  check('400 still has ACAO', res.headers.get('access-control-allow-origin') === '*');
}

// Disallowed host (open-proxy guard)
{
  const before = upstreamCalls;
  const res = await handler(proxyRequest('https://example.com/secret'));
  check('non-opensky host -> 403', res.status === 403, `status=${res.status}`);
  check('upstream NOT called for bad host', upstreamCalls === before);
}

// OPTIONS preflight
{
  const res = await handler(
    new Request(
      `http://localhost/opensky-proxy?url=${encodeURIComponent(TARGET)}`,
      { method: 'OPTIONS' },
    ),
  );
  check(
    'OPTIONS -> 204 + ACAO',
    res.status === 204 && res.headers.get('access-control-allow-origin') === '*',
  );
}

// Upstream failure -> 502 JSON with CORS
{
  globalThis.fetch = async () => {
    throw new Error('upstream unreachable');
  };
  const res = await handler(proxyRequest(TARGET));
  const body = await res.json();
  check('upstream throw -> 502', res.status === 502, `status=${res.status}`);
  check('502 body is JSON error', typeof body.error === 'string');
  check('502 still has ACAO', res.headers.get('access-control-allow-origin') === '*');
  globalThis.fetch = async (url, init) => {
    upstreamCalls++;
    const u = String(url);
    if (u.includes('opensky-network.org')) {
      if (upstreamMode === 'hang') {
        return new Promise((_resolve, reject) => {
          init?.signal?.addEventListener('abort', () =>
            reject(new Error('aborted')),
          );
        });
      }
      return new Response(
        JSON.stringify({ time: 1796487768, states: [] }),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      );
    }
    if (u.includes('api.ipify.org')) {
      return new Response(JSON.stringify({ ip: '203.0.113.10' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    }
    return realFetch(url, init);
  };
}

// Timeout: hanging upstream + short configured timeout -> 502 quickly
{
  globalThis.Netlify = {
    env: { get: (k) => (k === 'OPENSKY_TIMEOUT_MS' ? '300' : undefined) },
  };
  upstreamMode = 'hang';
  const started = Date.now();
  // AbortSignal.timeout's timer is unref'd in Node; with a socket-less mock
  // fetch the event loop would otherwise drain before it fires. A real
  // fetch keeps the loop alive via its socket. Heartbeat keeps it alive here.
  const keepAlive = setInterval(() => {}, 50);
  const res = await handler(proxyRequest(TARGET));
  clearInterval(keepAlive);
  const elapsed = Date.now() - started;
  check('hanging upstream -> 502', res.status === 502, `status=${res.status} ms=${elapsed}`);
  check('timeout respected (<5s)', elapsed < 5000, `ms=${elapsed}`);
  delete globalThis.Netlify;
  upstreamMode = 'ok';
}

// Diagnostic mode (mocked upstream)
{
  const res = await handler(new Request('http://localhost/opensky-proxy/diag'));
  const body = await res.json();
  check('diag -> 200 suitable (mocked)', res.status === 200 && body.suitable === true, `status=${res.status}`);
  check('diag provider is netlify', body.provider === 'netlify');
  check('diag reports egress ip (mocked)', body.egressIp === '203.0.113.10');
  check('diag tiny+egypt probed', body.tiny?.status === 200 && body.egypt?.status === 200);
}

globalThis.fetch = realFetch;
console.log(failures === 0 ? 'ALL PROXY TESTS PASSED' : `${failures} FAILURES`);
process.exit(failures === 0 ? 0 : 1);

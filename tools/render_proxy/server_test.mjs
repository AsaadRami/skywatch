// Local verification for server.js (Node 18+):
//   node tools/render_proxy/server_test.mjs
// Mocks the upstream OpenSky fetch; listens on an ephemeral localhost port.
import { createServer } from './server.js';

const realFetch = globalThis.fetch;
let upstreamCalls = 0;
let upstreamMode = 'ok'; // 'ok' | 'hang'

let serverBase = null;
globalThis.fetch = async (url, init) => {
  const u = String(url);
  // The test client also uses global fetch — never intercept localhost calls
  // to the server under test; only mock true upstream calls.
  if (serverBase && u.startsWith(serverBase)) return realFetch(url, init);
  upstreamCalls++;
  if (u.includes('opensky-network.org')) {
    if (upstreamMode === 'hang') {
      // Never resolves unless aborted (exercises the timeout path).
      return new Promise((_, reject) => {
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

const server = createServer();
await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
const base = `http://127.0.0.1:${server.address().port}`;
serverBase = base;

let failures = 0;
function check(name, cond, extra = '') {
  console.log(`${cond ? 'PASS' : 'FAIL'} ${name} ${extra}`);
  if (!cond) failures++;
}

const target =
  'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36';

// Health endpoint (Render health check)
{
  const res = await fetch(`${base}/health`);
  const body = await res.json();
  check('GET /health -> 200 ok', res.status === 200 && body.status === 'ok', `status=${res.status}`);
  check('health has ACAO', res.headers.get('access-control-allow-origin') === '*');
}

// Valid proxied request
{
  const before = upstreamCalls;
  const res = await fetch(`${base}/api/proxy?url=${encodeURIComponent(target)}`);
  const body = await res.json();
  check('valid proxy -> 200', res.status === 200, `status=${res.status}`);
  check('ACAO * present', res.headers.get('access-control-allow-origin') === '*');
  check('states proxied', body.time === 1796487768 && body.states[0][1] === 'EGY101');
  check('upstream called once', upstreamCalls === before + 1);
}

// Missing url param
{
  const res = await fetch(`${base}/api/proxy`);
  check('missing url -> 400', res.status === 400, `status=${res.status}`);
  check('400 still has ACAO', res.headers.get('access-control-allow-origin') === '*');
}

// Disallowed host (open-proxy guard)
{
  const before = upstreamCalls;
  const res = await fetch(
    `${base}/api/proxy?url=${encodeURIComponent('https://example.com/secret')}`,
  );
  check('non-opensky host -> 403', res.status === 403, `status=${res.status}`);
  check('upstream NOT called for bad host', upstreamCalls === before);
}

// OPTIONS preflight
{
  const res = await fetch(`${base}/api/proxy`, { method: 'OPTIONS' });
  check(
    'OPTIONS -> 204 + ACAO',
    res.status === 204 && res.headers.get('access-control-allow-origin') === '*',
  );
}

// Unknown route -> 404 JSON (with CORS, so browsers can read it)
{
  const res = await fetch(`${base}/nope`);
  check('unknown route -> 404', res.status === 404, `status=${res.status}`);
}

// Timeout path: hanging upstream + short configured timeout -> 502 with ACAO
{
  process.env.OPENSKY_TIMEOUT_MS = '300';
  upstreamMode = 'hang';
  const started = Date.now();
  const res = await fetch(`${base}/api/proxy?url=${encodeURIComponent(target)}`);
  const body = await res.json();
  const elapsed = Date.now() - started;
  check('hanging upstream -> 502', res.status === 502, `status=${res.status} ms=${elapsed}`);
  check('timeout body is JSON error', typeof body.error === 'string');
  check('502 still has ACAO', res.headers.get('access-control-allow-origin') === '*');
  check('timeout respected (<5s)', elapsed < 5000, `ms=${elapsed}`);
  upstreamMode = 'ok';
  delete process.env.OPENSKY_TIMEOUT_MS;
}

// Diagnostic endpoint shape (mocked upstream)
{
  const res = await fetch(`${base}/api/diag`);
  const body = await res.json();
  check('diag -> 200 suitable (mocked)', res.status === 200 && body.suitable === true, `status=${res.status}`);
  check('diag reports egress ip (mocked)', body.egressIp === '203.0.113.10');
  check('diag tiny+egypt probed', body.tiny?.status === 200 && body.egypt?.status === 200);
}

server.close();
globalThis.fetch = realFetch;
console.log(failures === 0 ? 'ALL SERVER TESTS PASSED' : `${failures} FAILURES`);
process.exit(failures === 0 ? 0 : 1);

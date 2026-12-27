// Local verification for server.js (Node 20+):
//   node tools/local_proxy/server_test.mjs
// Mocks the upstream OpenSky fetch; listens on an ephemeral localhost port.
// Mocked results prove handler logic only — run the real proxy + /diag for
// actual OpenSky connectivity evidence.
import { createServer } from './server.js';

const realFetch = globalThis.fetch;
let upstreamCalls = 0;
let upstreamMode = 'ok'; // 'ok' | 'hang'
let serverBase = null;

globalThis.fetch = async (url, init) => {
  const u = String(url);
  // Never intercept the test client's own calls to the server under test.
  if (serverBase && u.startsWith(serverBase)) return realFetch(url, init);
  upstreamCalls++;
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
      {
        status: 200,
        headers: {
          'Content-Type': 'application/json',
          'x-rate-limit-retry-after-seconds': '7200',
          'x-rate-limit-remaining': '42',
        },
      },
    );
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

const TARGET =
  'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36';
const LOCAL_ORIGIN = { Origin: 'http://localhost:8765' };

// Health + CORS reflection for localhost origins
{
  const res = await fetch(`${base}/health`, { headers: LOCAL_ORIGIN });
  const body = await res.json();
  check('GET /health -> 200 ok', res.status === 200 && body.status === 'ok', `status=${res.status}`);
  check(
    'localhost origin reflected',
    res.headers.get('access-control-allow-origin') === 'http://localhost:8765',
  );
}

// Non-localhost origin gets no ACAO (browser would block it)
{
  const res = await fetch(`${base}/health`, {
    headers: { Origin: 'https://evil.example' },
  });
  check(
    'non-local origin NOT reflected',
    res.headers.get('access-control-allow-origin') === null,
  );
}

// Valid proxied request
{
  const before = upstreamCalls;
  const res = await fetch(
    `${base}/opensky-proxy?url=${encodeURIComponent(TARGET)}`,
    { headers: { Origin: 'http://127.0.0.1:8765' } },
  );
  const body = await res.json();
  check('valid proxy -> 200', res.status === 200, `status=${res.status}`);
  check(
    '127.0.0.1 origin reflected',
    res.headers.get('access-control-allow-origin') === 'http://127.0.0.1:8765',
  );
  check('states proxied', body.time === 1796487768 && body.states[0][1] === 'EGY101');
  check('upstream called once', upstreamCalls === before + 1);
  check(
    'Cache-Control relayed',
    res.headers.get('cache-control') === 'public, max-age=30',
  );
  check(
    'rate-limit headers forwarded',
    res.headers.get('x-rate-limit-retry-after-seconds') === '7200' &&
      res.headers.get('x-rate-limit-remaining') === '42',
  );
}

// Missing url param
{
  const res = await fetch(`${base}/opensky-proxy`, { headers: LOCAL_ORIGIN });
  check('missing url -> 400', res.status === 400, `status=${res.status}`);
}

// Disallowed host
{
  const before = upstreamCalls;
  const res = await fetch(
    `${base}/opensky-proxy?url=${encodeURIComponent('https://example.com/secret')}`,
    { headers: LOCAL_ORIGIN },
  );
  check('non-opensky host -> 403', res.status === 403, `status=${res.status}`);
  check('upstream NOT called for bad host', upstreamCalls === before);
}

// Preflight from localhost origin
{
  const res = await fetch(`${base}/opensky-proxy?url=${encodeURIComponent(TARGET)}`, {
    method: 'OPTIONS',
    headers: LOCAL_ORIGIN,
  });
  check(
    'OPTIONS -> 204 + reflected ACAO',
    res.status === 204 &&
      res.headers.get('access-control-allow-origin') === 'http://localhost:8765',
  );
}

// Timeout: hanging upstream + short env timeout -> 502 with CORS
{
  process.env.OPENSKY_TIMEOUT_MS = '300';
  upstreamMode = 'hang';
  const keepAlive = setInterval(() => {}, 50);
  const started = Date.now();
  const res = await fetch(
    `${base}/opensky-proxy?url=${encodeURIComponent(TARGET)}`,
    { headers: LOCAL_ORIGIN },
  );
  const elapsed = Date.now() - started;
  clearInterval(keepAlive);
  check('hanging upstream -> 502', res.status === 502, `status=${res.status} ms=${elapsed}`);
  check('timeout respected (<5s)', elapsed < 5000, `ms=${elapsed}`);
  delete process.env.OPENSKY_TIMEOUT_MS;
  upstreamMode = 'ok';
}

// Diagnostic mode (mocked upstream)
{
  const res = await fetch(`${base}/opensky-proxy/diag`, { headers: LOCAL_ORIGIN });
  const body = await res.json();
  check('diag -> 200 suitable (mocked)', res.status === 200 && body.suitable === true, `status=${res.status}`);
  check('diag tiny+egypt probed', body.tiny?.status === 200 && body.egypt?.status === 200);
  check('diag states counts present', body.egypt?.states === 1);
}

server.close();
globalThis.fetch = realFetch;
console.log(failures === 0 ? 'ALL SERVER TESTS PASSED' : `${failures} FAILURES`);
process.exit(failures === 0 ? 0 : 1);

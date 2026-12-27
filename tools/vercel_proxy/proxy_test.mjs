// Local verification for api/proxy.js (Node 18+):
//   node tools/vercel_proxy/proxy_test.mjs
// Mocks the upstream OpenSky fetch; no network required.
import handler from './api/proxy.js';

let upstreamCalls = 0;
globalThis.fetch = async (url) => {
  upstreamCalls++;
  if (String(url).includes('opensky-network.org')) {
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
  throw new Error('unexpected upstream: ' + url);
};

function mockRes() {
  return {
    headers: {},
    statusCode: null,
    body: null,
    setHeader(k, v) { this.headers[k.toLowerCase()] = v; },
    status(code) { this.statusCode = code; return this; },
    send(body) { this.body = body; return this; },
    end(body) { this.body = body; return this; },
  };
}

let failures = 0;
function check(name, cond, extra = '') {
  console.log(`${cond ? 'PASS' : 'FAIL'} ${name} ${extra}`);
  if (!cond) failures++;
}

const target =
  'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36';

// Valid proxied request
let res = mockRes();
await handler({ method: 'GET', query: { url: target } }, res);
let body =
  typeof res.body === 'string'
    ? JSON.parse(res.body)
    : JSON.parse(Buffer.from(res.body).toString('utf8'));
check('valid request -> 200', res.statusCode === 200, `status=${res.statusCode}`);
check('ACAO * present', res.headers['access-control-allow-origin'] === '*');
check('states proxied', body && body.time === 1796487768 && body.states[0][1] === 'EGY101');
check('upstream called once', upstreamCalls === 1);

// Missing url
res = mockRes();
await handler({ method: 'GET', query: {} }, res);
check('missing url -> 400', res.statusCode === 400, `status=${res.statusCode}`);
check('400 still has ACAO', res.headers['access-control-allow-origin'] === '*');

// Disallowed host
const before = upstreamCalls;
res = mockRes();
await handler({ method: 'GET', query: { url: 'https://example.com/secret' } }, res);
check('non-opensky host -> 403', res.statusCode === 403, `status=${res.statusCode}`);
check('upstream NOT called for bad host', upstreamCalls === before);

// OPTIONS preflight
res = mockRes();
await handler({ method: 'OPTIONS', query: {} }, res);
check('OPTIONS -> 204 + ACAO', res.statusCode === 204 && res.headers['access-control-allow-origin'] === '*');

// Upstream failure -> 502 JSON with ACAO
globalThis.fetch = async () => { throw new Error('upstream unreachable'); };
res = mockRes();
await handler({ method: 'GET', query: { url: target } }, res);
body =
  typeof res.body === 'string'
    ? JSON.parse(res.body)
    : JSON.parse(Buffer.from(res.body).toString('utf8'));
check('upstream throw -> 502', res.statusCode === 502, `status=${res.statusCode}`);
check('502 body is JSON error', body && typeof body.error === 'string');
check('502 still has ACAO', res.headers['access-control-allow-origin'] === '*');

console.log(failures === 0 ? 'ALL PROXY TESTS PASSED' : `${failures} FAILURES`);
process.exit(failures === 0 ? 0 : 1);

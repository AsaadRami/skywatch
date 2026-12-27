// Local verification for worker.js (Node 18+):
//   node tools/opensky_proxy/worker_test.mjs
// Mocks the upstream OpenSky fetch; no network required.
import worker from './worker.js';

let upstreamCalls = 0;
const realFetch = globalThis.fetch;

globalThis.fetch = async (url, init) => {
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
  return realFetch(url, init);
};

async function call(path, init) {
  return worker.fetch(new Request('https://proxy.test' + path, init));
}

let failures = 0;
function check(name, cond, extra = '') {
  console.log(`${cond ? 'PASS' : 'FAIL'} ${name} ${extra}`);
  if (!cond) failures++;
}

const target = encodeURIComponent(
  'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36',
);

const r1 = await call('/?url=' + target);
const j1 = await r1.json();
check('valid request -> 200', r1.status === 200, `status=${r1.status}`);
check('ACAO * present', r1.headers.get('access-control-allow-origin') === '*');
check('states parsed', Array.isArray(j1.states) && j1.states[0][0] === 'abc123');
check('upstream called once', upstreamCalls === 1);

const r2 = await call('/');
check('missing url -> 400', r2.status === 400, `status=${r2.status}`);
check('400 still has ACAO', r2.headers.get('access-control-allow-origin') === '*');

const before = upstreamCalls;
const r3 = await call('/?url=' + encodeURIComponent('https://example.com/secret'));
check('non-opensky host -> 403', r3.status === 403, `status=${r3.status}`);
check('upstream NOT called for bad host', upstreamCalls === before);

const r4 = await call('/?url=' + target, { method: 'OPTIONS' });
check('OPTIONS -> 204 + ACAO', r4.status === 204 && r4.headers.get('access-control-allow-origin') === '*');

globalThis.fetch = async () => {
  throw new Error('upstream unreachable');
};
const r5 = await call('/?url=' + target);
const j5 = await r5.json();
check('upstream throw -> 502', r5.status === 502, `status=${r5.status}`);
check('502 body is JSON error', typeof j5.error === 'string');
check('502 still has ACAO', r5.headers.get('access-control-allow-origin') === '*');

console.log(failures === 0 ? 'ALL WORKER TESTS PASSED' : `${failures} FAILURES`);
process.exit(failures === 0 ? 0 : 1);

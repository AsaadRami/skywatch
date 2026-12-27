// SkyWatch proxy egress diagnostic — Vercel Serverless Function.
//
// TEMPORARY verification endpoint: measures whether this deployment's egress
// can actually reach the OpenSky API (small bbox + Egypt bbox), so a provider
// is never declared suitable on mocked results. Delete after verification,
// or keep harmlessly (it only reads public OpenSky data).
//
//   GET https://<your-vercel-domain>/api/diag

const USER_AGENT = 'SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)';

const CASES = {
  tiny: 'https://opensky-network.org/api/states/all?lamin=29.9&lomin=30.9&lamax=30.1&lomax=31.1',
  egypt:
    'https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36',
};

async function probe(name, url) {
  const started = Date.now();
  try {
    const res = await fetch(url, {
      headers: { Accept: 'application/json', 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(25000),
    });
    const text = await res.text();
    let states = null;
    let time = null;
    try {
      const json = JSON.parse(text);
      time = json.time ?? null;
      states = Array.isArray(json.states) ? json.states.length : json.states;
    } catch {
      // non-JSON body: recorded via bodyStart below
    }
    return {
      status: res.status,
      ms: Date.now() - started,
      time,
      states,
      bodyStart: text.slice(0, 120),
    };
  } catch (err) {
    return { error: String(err), ms: Date.now() - started };
  }
}

async function egressIp() {
  try {
    const res = await fetch('https://api.ipify.org?format=json', {
      signal: AbortSignal.timeout(8000),
    });
    const json = await res.json();
    return json.ip || null;
  } catch {
    return null;
  }
}

export default async function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Content-Type', 'application/json');
  res.setHeader('Cache-Control', 'no-store');

  const [tiny, egypt, ip] = await Promise.all([
    probe('tiny', CASES.tiny),
    probe('egypt', CASES.egypt),
    egressIp(),
  ]);

  const ok = (r) => r.status === 200 && typeof r.time === 'number';
  res.status(200).send(
    JSON.stringify(
      {
        provider: 'vercel',
        egressIp: ip,
        tiny,
        egypt,
        suitable: ok(tiny) && ok(egypt),
      },
      null,
      2,
    ),
  );
}

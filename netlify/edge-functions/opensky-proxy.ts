// SkyWatch OpenSky CORS proxy — Netlify Edge Function (Deno-compatible).
//
// Why: OpenSky responds with a fixed
// `Access-Control-Allow-Origin: https://opensky-network.org`, so browsers on
// any other origin cannot read its API responses. This function forwards the
// request server-side and re-emits it with `Access-Control-Allow-Origin: *`.
//
// Usage (matches FlightsConfig.webProxyUrlTemplate in the app):
//   GET https://<your-site>.netlify.app/opensky-proxy?url=<encoded OpenSky URL>
//
// Only opensky-network.org targets are proxied (not an open proxy), there are
// no secrets and no auth: the endpoint is public by design, like the OpenSky
// anonymous API itself.
//
// Temporary diagnostic mode (egress verification before adopting a host):
//   GET .../opensky-proxy/diag   (or ?diag=1)
// probes a tiny + Egypt bounding box against OpenSky and reports
// status/latency/states plus a `suitable` verdict. Remove after verification
// if desired; it only reads public OpenSky data.
//
// History: Cloudflare Workers egress is tarpitted by OpenSky (HTTP 522) and
// its workers.dev IPs are unreachable from some networks; Firebase Functions
// would require Blaze billing; Vercel is excluded by project decision. This
// keeps the identical ?url= contract on Netlify Edge (Deno isolates).
//
// Routing is declared in netlify.toml ([[edge_functions]] for
// /opensky-proxy and /opensky-proxy/*); no config export needed here.

const ALLOWED_HOST = "opensky-network.org";
const USER_AGENT = "SkyWatch/1.0 (+https://github.com/AsaadRami/skywatch)";

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Access-Control-Allow-Headers": "Accept, Content-Type",
  "Access-Control-Max-Age": "86400",
};

const DIAG_CASES = {
  tiny:
    "https://opensky-network.org/api/states/all?lamin=29.9&lomin=30.9&lamax=30.1&lomax=31.1",
  egypt:
    "https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36",
};

interface NetlifyEnv {
  env?: { get?: (key: string) => string | undefined };
}

function timeoutMs(): number {
  try {
    const netlify = (globalThis as unknown as { Netlify?: NetlifyEnv })
      .Netlify;
    const parsed = Number(netlify?.env?.get?.("OPENSKY_TIMEOUT_MS"));
    return Number.isFinite(parsed) && parsed > 0 ? parsed : 20000;
  } catch {
    return 20000;
  }
}

function jsonResponse(status: number, payload: unknown): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

interface ProbeResult {
  status?: number;
  ms: number;
  time?: number | null;
  states?: number | unknown[] | null;
  bodyStart?: string;
  error?: string;
}

async function probeUpstream(
  url: string,
  timeout: number,
): Promise<ProbeResult> {
  const started = Date.now();
  try {
    const upstream = await fetch(url, {
      headers: { Accept: "application/json", "User-Agent": USER_AGENT },
      signal: AbortSignal.timeout(timeout),
    });
    const text = await upstream.text();
    let time: number | null = null;
    let states: ProbeResult["states"] = null;
    try {
      const json = JSON.parse(text);
      time = typeof json.time === "number" ? json.time : null;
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

async function handleDiag(): Promise<Response> {
  const timeout = Math.max(timeoutMs(), 25000);
  const [tiny, egypt] = await Promise.all([
    probeUpstream(DIAG_CASES.tiny, timeout),
    probeUpstream(DIAG_CASES.egypt, timeout),
  ]);

  let egressIp: string | null = null;
  try {
    const ipRes = await fetch("https://api.ipify.org?format=json", {
      signal: AbortSignal.timeout(8000),
    });
    const json = await ipRes.json();
    egressIp = typeof json.ip === "string" ? json.ip : null;
  } catch {
    egressIp = null;
  }

  const ok = (r: ProbeResult) => r.status === 200 && typeof r.time === "number";
  return jsonResponse(200, {
    provider: "netlify",
    egressIp,
    tiny,
    egypt,
    suitable: ok(tiny) && ok(egypt),
  });
}

async function handleProxy(url: URL): Promise<Response> {
  const targetParam = url.searchParams.get("url");
  if (!targetParam) {
    return jsonResponse(400, {
      error: "Missing ?url=<encoded OpenSky URL>",
    });
  }

  let target: URL;
  try {
    target = new URL(targetParam);
  } catch {
    return jsonResponse(400, { error: "Invalid url parameter" });
  }
  if (target.protocol !== "https:" || target.hostname !== ALLOWED_HOST) {
    return jsonResponse(403, {
      error: "Only opensky-network.org targets are proxied",
    });
  }

  try {
    const upstream = await fetch(target.toString(), {
      headers: { Accept: "application/json", "User-Agent": USER_AGENT },
      signal: AbortSignal.timeout(timeoutMs()),
    });
    const body = await upstream.arrayBuffer();
    return new Response(body, {
      status: upstream.status,
      headers: {
        ...CORS_HEADERS,
        "Content-Type": upstream.headers.get("content-type") ||
          "application/json",
        "Cache-Control": "public, max-age=30",
      },
    });
  } catch {
    return jsonResponse(502, { error: "Upstream request failed" });
  }
}

export default async function handler(request: Request): Promise<Response> {
  const url = new URL(request.url);

  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (request.method !== "GET") {
    return jsonResponse(405, { error: "Method not allowed" });
  }

  const isDiag = url.pathname.endsWith("/diag") || url.searchParams.has("diag");
  if (isDiag) {
    return handleDiag();
  }

  return handleProxy(url);
}

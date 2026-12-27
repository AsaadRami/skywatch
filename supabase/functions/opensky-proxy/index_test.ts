// Local tests for the Supabase Edge Function (mocked upstream, no network):
//   deno test --allow-env supabase/functions/opensky-proxy/index_test.ts
import { handleRequest } from "./index.ts";

const realFetch = globalThis.fetch;
let upstreamCalls = 0;
let upstreamMode: "ok" | "hang" = "ok";

function installMockFetch() {
  globalThis.fetch =
    (async (url: string | URL | Request, init?: RequestInit) => {
      upstreamCalls++;
      const u = String(url);
      if (u.includes("opensky-network.org")) {
        if (upstreamMode === "hang") {
          return new Promise((_resolve, reject) => {
            init?.signal?.addEventListener(
              "abort",
              () => reject(new Error("aborted")),
            );
          });
        }
        return new Response(
          JSON.stringify({
            time: 1796487768,
            states: [
              [
                "abc123",
                "EGY101",
                "Egypt",
                null,
                null,
                30.29,
                27.16,
                10668,
                false,
                250,
                128,
                null,
              ],
            ],
          }),
          { status: 200, headers: { "Content-Type": "application/json" } },
        );
      }
      if (u.includes("api.ipify.org")) {
        return new Response(JSON.stringify({ ip: "203.0.113.10" }), {
          status: 200,
          headers: { "Content-Type": "application/json" },
        });
      }
      return realFetch(url, init);
    }) as typeof fetch;
}

function restoreFetch() {
  globalThis.fetch = realFetch;
  upstreamMode = "ok";
}

function assert(cond: boolean, message: string) {
  if (!cond) throw new Error(message);
}

const TARGET =
  "https://opensky-network.org/api/states/all?lamin=22&lomin=24.5&lamax=32&lomax=36";

function proxyUrl(target: string) {
  return `http://localhost:8000/functions/v1/opensky-proxy?url=${
    encodeURIComponent(target)
  }`;
}

Deno.test("valid proxied request -> 200 with CORS and body", async () => {
  installMockFetch();
  try {
    const res = await handleRequest(new Request(proxyUrl(TARGET)));
    const body = await res.json();
    assert(res.status === 200, `expected 200, got ${res.status}`);
    assert(
      res.headers.get("access-control-allow-origin") === "*",
      "ACAO * missing",
    );
    assert(body.time === 1796487768, "time mismatch");
    assert(body.states[0][1] === "EGY101", "states mismatch");
    assert(
      upstreamCalls === 1,
      `expected 1 upstream call, got ${upstreamCalls}`,
    );
  } finally {
    restoreFetch();
  }
});

Deno.test("missing url param -> 400 with CORS", async () => {
  installMockFetch();
  try {
    const res = await handleRequest(
      new Request("http://localhost/functions/v1/opensky-proxy"),
    );
    assert(res.status === 400, `expected 400, got ${res.status}`);
    assert(
      res.headers.get("access-control-allow-origin") === "*",
      "ACAO * missing on 400",
    );
  } finally {
    restoreFetch();
  }
});

Deno.test("non-opensky host -> 403 and upstream not called", async () => {
  installMockFetch();
  try {
    upstreamCalls = 0;
    const res = await handleRequest(
      new Request(proxyUrl("https://example.com/secret")),
    );
    assert(res.status === 403, `expected 403, got ${res.status}`);
    assert(upstreamCalls === 0, `upstream called ${upstreamCalls} times`);
  } finally {
    restoreFetch();
  }
});

Deno.test("OPTIONS preflight -> 204 with CORS", async () => {
  const res = await handleRequest(
    new Request(proxyUrl(TARGET), { method: "OPTIONS" }),
  );
  assert(res.status === 204, `expected 204, got ${res.status}`);
  assert(
    res.headers.get("access-control-allow-origin") === "*",
    "ACAO * missing on preflight",
  );
});

Deno.test("upstream failure -> 502 JSON with CORS", async () => {
  globalThis.fetch = (async () => {
    throw new Error("upstream unreachable");
  }) as typeof fetch;
  try {
    const res = await handleRequest(new Request(proxyUrl(TARGET)));
    const body = await res.json();
    assert(res.status === 502, `expected 502, got ${res.status}`);
    assert(typeof body.error === "string", "error field missing");
    assert(
      res.headers.get("access-control-allow-origin") === "*",
      "ACAO * missing on 502",
    );
  } finally {
    restoreFetch();
  }
});

Deno.test("hanging upstream respects timeout -> 502 quickly", async () => {
  installMockFetch();
  upstreamMode = "hang";
  Deno.env.set("OPENSKY_TIMEOUT_MS", "300");
  try {
    const started = Date.now();
    const res = await handleRequest(new Request(proxyUrl(TARGET)));
    const elapsed = Date.now() - started;
    assert(res.status === 502, `expected 502, got ${res.status}`);
    assert(elapsed < 5000, `timeout not respected: ${elapsed}ms`);
  } finally {
    Deno.env.delete("OPENSKY_TIMEOUT_MS");
    restoreFetch();
  }
});

Deno.test("diag mode reports suitable with mocked upstream", async () => {
  installMockFetch();
  try {
    const res = await handleRequest(
      new Request("http://localhost/functions/v1/opensky-proxy/diag"),
    );
    const body = await res.json();
    assert(res.status === 200, `expected 200, got ${res.status}`);
    assert(body.suitable === true, "expected suitable=true");
    assert(body.egressIp === "203.0.113.10", "egress ip mismatch");
    assert(body.tiny?.status === 200, "tiny probe failed");
    assert(body.egypt?.status === 200, "egypt probe failed");
  } finally {
    restoreFetch();
  }
});

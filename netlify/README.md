# SkyWatch OpenSky Proxy — Netlify Edge Functions

Diagnostic/proxy deployment of the SkyWatch OpenSky CORS proxy on Netlify
Edge Functions (Deno isolates). Same `?url=` contract as the Cloudflare
Worker (`tools/opensky_proxy/`), Render (`tools/render_proxy/`), Vercel
(`tools/vercel_proxy/`, excluded by decision), and Firebase (`functions/`,
undeployed fallback) versions — only the hosting differs.

## Routes (see `netlify.toml`)

- `GET /opensky-proxy?url=<encoded OpenSky URL>` — the proxy (Flutter contract)
- `GET /opensky-proxy/diag` — temporary egress diagnostic (tiny + Egypt bbox
  probes to OpenSky: status, latency, states count, egress IP, `suitable`)

Only `https://opensky-network.org` targets are proxied. CORS `*` on every
response. 20s upstream timeout (`OPENSKY_TIMEOUT_MS` env override via
`Netlify.env`). No secrets, no auth required.

## Deploy (not done yet — manual step)

Prerequisites: a Netlify account (free plan, no credit card), Netlify CLI
logged in (`netlify login`), repo pushed to GitHub *or* deploy from this
directory.

```bash
netlify link            # once: connect this repo to a Netlify site
netlify deploy --prod   # deploys edge functions per netlify.toml
```

Then verify egress before wiring the app:

```
https://<your-site>.netlify.app/opensky-proxy/diag
```

Proceed only if `"suitable": true`. Then set the Flutter default
`webProxyUrlTemplate` to
`https://<your-site>.netlify.app/opensky-proxy?url={url}`.

## Local tests (mocked upstream, no network)

```bash
node netlify/edge-functions/opensky-proxy_test.mjs
deno check netlify/edge-functions/opensky-proxy.ts
```

Mocked tests prove handler logic only — real provider egress to OpenSky is
proven solely by the deployed `/diag` endpoint.

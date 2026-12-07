# SkyWatch OpenSky Proxy — Render (free)

Standard Node.js HTTP server (zero dependencies, Node ≥ 20) that forwards
OpenSky requests server-side so the Flutter **web** build can read them
(OpenSky only allows its own origin in browsers:
`Access-Control-Allow-Origin: https://opensky-network.org`).
Android/desktop call OpenSky directly and never use this proxy.

Routes:

| Route | Purpose |
| --- | --- |
| `GET /health` | Render health check → `{"status":"ok",...}` |
| `GET /api/proxy?url=<encoded OpenSky URL>` | The proxy (Flutter contract) |
| `GET /api/diag` | Temporary egress diagnostic (tiny + Egypt bbox probes to OpenSky with status/latency/states + egress IP) |

Security: only `https://opensky-network.org` targets are proxied; CORS `*`
on every response including errors; upstream timeout (20s, `OPENSKY_TIMEOUT_MS`
overridable); no credentials anywhere.

## Deploy (GitHub-connected, ~5 minutes)

Prerequisite: this repo committed + pushed to GitHub
(`https://github.com/AsaadRami/skywatch`), because the Phase 3 tree is not
committed yet.

Option A — Blueprint (recommended): Render Dashboard → New → Blueprint →
connect the repo → Render reads root `render.yaml` → Apply.

Option B — Manual Web Service: New → Web Service → connect repo, with:

- Root Directory: `tools/render_proxy`
- Runtime: Node
- Build Command: `npm install`
- Start Command: `npm start`
- Health Check Path: `/health`
- Instance Type: Free

Notes: Render free web services spin down when idle (first request after
idle can take ~50s while it wakes — the app's 60s proxy timeout + retry
covers this), and spin-down may also serve 502/503 during wake. No credit
card is required for the free instance type.

## Verify egress BEFORE switching the app (critical gate)

Open `https://<your-service>.onrender.com/api/diag`:

- `"suitable": true` with both probes HTTP 200 → provider can reach OpenSky. Proceed.
- HTTP 522/timeout in probes → OpenSky is tarpitting Render's egress too; do
  not wire the app to it — try the next provider (see Fallback below).

History: this exact failure hit Cloudflare Workers (522 from CF egress) after
their `workers.dev` IPs also proved unreachable from some networks. Vercel is
excluded by project decision; Firebase Functions would require Blaze billing.

## Wire into the Flutter app (only after diag passes)

In `lib/features/flight_tracking/domain/repositories/flights_repository.dart`
set the default `webProxyUrlTemplate` to:

```dart
'https://<your-service>.onrender.com/api/proxy?url={url}'
```

Then rebuild web and verify markers in Chrome. Delete `/api/diag` (and
redeploy) once verified, if desired.

## Local tests (mocked upstream, no network)

```bash
node tools/render_proxy/server_test.mjs
```

## Fallback if Render egress fails: Supabase Edge Functions

Same logic ports to `Deno.serve` (single file, `?url=` contract preserved):
create a free Supabase project, `supabase functions deploy opensky-proxy`,
point the template at `https://<project-ref>.supabase.co/functions/v1/opensky-proxy?url={url}`.
Egress (AWS) must pass the same `/api/diag`-style probe before adoption —
never declare a provider suitable without a real OpenSky 200.

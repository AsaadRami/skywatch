# SkyWatch OpenSky Proxy — Vercel (free tier)

Serverless proxy so the Flutter web build can read OpenSky data in browsers.
OpenSky only allows its own origin (`Access-Control-Allow-Origin:
https://opensky-network.org`), so direct browser calls are CORS-blocked.

## Why Vercel (and why not the previous hosts)

| Provider | Free tier | Card required | Notes for SkyWatch |
| --- | --- | --- | --- |
| **Vercel Hobby** | ~1M function invocations/mo, 100 GB transfer | No (personal use) | **Chosen.** Generous for 120s polling (~22k calls/mo). EU region (`fra1`) configurable, close to OpenSky's servers. |
| Netlify Free | 300 credits/mo, hard cap, no auto-recharge | No | Function compute+bandwidth credits risk exhaustion at 120s polling; site pauses at cap. Viable fallback. |
| Deno Deploy | Free tier exists | No (GitHub sign-in) | Viable fallback; smaller ecosystem, CLI deploy differs. |
| Cloudflare Workers | Free | No | **Rejected empirically:** `workers.dev` subdomain IPs unreachable from Egypt networks (TCP timeout), and OpenSky returns HTTP 522 to Cloudflare egress. |
| Firebase Functions | Requires Blaze (paid plan) | Yes (billing) | Rejected: billing not wanted. Code kept undeployed in `/functions/` as fallback. |

> Egress caveat: no provider is declared suitable until `/api/diag` (below)
> returns `suitable: true` from a real deployment. OpenSky tarpits some
> datacenter egress ranges (observed: Cloudflare → HTTP 522 after ~20s).

## Deploy (one-time, ~2 minutes)

```bash
vercel login            # interactive, in your browser — never paste tokens anywhere
cd tools/vercel_proxy
vercel --prod           # deploys api/proxy.js + api/diag.js, prints production URL
```

## Verify egress BEFORE wiring the app (Phase 2 gate)

Open `https://<your-production-url>/api/diag` in a browser. Suitable =
`"suitable": true` with both probes at HTTP 200 (tiny + Egypt bbox), plus a
sane latency. If `suitable: false`, check `egressIp` and try another function
region in `vercel.json` (e.g. `lhr1`, `cdg1`, `iad1`) — redeploy and retest.

Local logic check (mocked upstream, no network):

```bash
node tools/vercel_proxy/proxy_test.mjs
```

## Wire into the Flutter app

In `lib/features/flight_tracking/domain/repositories/flights_repository.dart`,
set the default `webProxyUrlTemplate` to:

```dart
'https://<your-production-url>/api/proxy?url={url}'
```

(Android/desktop continue calling OpenSky directly; only web is proxied.)

## Delete the diagnostic afterwards (optional)

`/api/diag` only reads public OpenSky data, but remove `api/diag.js` and
redeploy once verification passes to keep the surface minimal.

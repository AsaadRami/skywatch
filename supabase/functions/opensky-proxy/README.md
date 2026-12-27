# SkyWatch OpenSky Proxy — Supabase Edge Function

Forwards OpenSky requests server-side so the Flutter **web** build can read
them (OpenSky only allows its own origin in browsers). Identical `?url=`
contract to the Cloudflare Worker (`tools/opensky_proxy/`) and Render
(`tools/render_proxy/`) versions — only the hosting differs. Firebase
`functions/` remains untouched and undeployed (fallback).

## Deploy

```bash
supabase link --project-ref <your-project-ref>
supabase functions deploy opensky-proxy
```

`verify_jwt = false` is set in `supabase/config.toml`: the endpoint is
public by design (host-locked to `opensky-network.org`, read-only), so the
Flutter web client needs **no key at all** — never embed the service-role
key. Invoke with the anon key header or none, per that setting.

Expected URL once deployed:

```
https://<project-ref>.supabase.co/functions/v1/opensky-proxy?url=<encoded OpenSky URL>
```

## Verify egress before wiring the app (critical gate)

```
GET https://<project-ref>.supabase.co/functions/v1/opensky-proxy/diag
```

Proceed only if `"suitable": true` (tiny + Egypt bbox probes return
HTTP 200 with valid OpenSky JSON). Then set the Flutter default
`webProxyUrlTemplate` to the URL above (`.../opensky-proxy?url={url}`).
Delete diag mode (the `/diag` branch in `index.ts`) after verification if
desired.

## Local tests (mocked upstream, no network)

```bash
deno test --allow-env supabase/functions/opensky-proxy/index_test.ts
```

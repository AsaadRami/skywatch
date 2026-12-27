# SkyWatch OpenSky CORS Proxy

OpenSky (`https://opensky-network.org/api/states/all`) only allows its own
origin in browsers:

```
Access-Control-Allow-Origin: https://opensky-network.org
```

So the web build cannot call OpenSky directly from Chrome (or any other
origin) — the browser blocks the response. Android/iOS/desktop are
unaffected (no CORS) and the app calls OpenSky directly there.

`worker.js` is a minimal Cloudflare Worker that forwards the request
server-side and re-emits it with `Access-Control-Allow-Origin: *`. It only
proxies `opensky-network.org` targets (not an open proxy).

## Deploy (Cloudflare, free tier is enough)

1. Cloudflare Dashboard → Workers & Pages → Create → Worker.
2. Replace the default script with `worker.js`, Deploy.
3. Note your worker URL, e.g. `https://skywatch-opensky-proxy.<account>.workers.dev`.

Or with Wrangler:

```bash
npx wrangler deploy worker.js --name skywatch-opensky-proxy
```

## Wire it into the app

In `lib/features/flight_tracking/presentation/providers/flights_providers.dart`
(or wherever `FlightsConfig` is provided), set:

```dart
const FlightsConfig(
  webProxyUrlTemplate: 'https://<your-worker>.workers.dev/?url={url}',
)
```

`{url}` is replaced with the fully URL-encoded OpenSky request URL
(including the `lamin/lomin/lamax/lomax` bounding-box query).

Until a self-hosted proxy is configured, the app falls back to the public
allorigins proxy on web (`OpenSkyRemoteDataSource.defaultWebProxyTemplate`),
which is rate-limited and unreliable against OpenSky — the Live Map then
shows its error state with Retry instead of fabricated data.

## Firebase alternative

The same logic fits a Firebase Cloud Function (HTTPS endpoint returning the
OpenSky JSON with `Access-Control-Allow-Origin: *`); point
`webProxyUrlTemplate` at its URL (`.../?url={url}`) or adapt the template
to the function's path style. Not deployed by default; see the Phase 3
review notes.

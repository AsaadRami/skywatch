<div align="center">

# SkyWatch

**Explore the airspace above a city, follow a callsign, and see where aircraft are registered.**

Flutter for Android and Web · OpenSky Network · Firebase

[Android build](https://github.com/AsaadRami/skywatch/releases/tag/v1.0.0-preview.1) &nbsp; · &nbsp; [15-second demo](docs/skywatch-demo.mp4) &nbsp; · &nbsp; [Quick start](#quick-start) &nbsp; · &nbsp; [Architecture](#architecture)

[دليل الاستخدام بالعربي](docs/SkyWatch-User-Guide-AR.pdf) &nbsp; · &nbsp; [شرح الكود بالعربي](docs/SkyWatch-Code-Guide-AR.pdf)

<img src="docs/screens/live_map.png" width="29%" alt="Aircraft over Egypt on the live map"> &nbsp;
<img src="docs/screens/03-details.png" width="29%" alt="Flight details with altitude, speed and heading"> &nbsp;
<img src="docs/screens/04-statistics.png" width="29%" alt="Regional aircraft counts and registration countries">

<sub>Map, flight details and statistics. Screenshots and demo use sample aircraft. Map © OpenStreetMap contributors.</sub>

</div>

## Try a flight search

1. **Choose an area.** Start over Egypt, select Cairo, Dubai or Central Europe, or move the map and confirm a custom region. Save the boundaries to revisit them later.
2. **Find an aircraft.** Tap a marker or search the list by callsign or ICAO24. Sort by speed or altitude. Aircraft without coordinates still appear in the list.
3. **Follow a callsign.** Bookmark a flight to see when it appears in the selected region. SkyWatch falls back to the aircraft identifier when the callsign is missing.
4. **Read the snapshot.** Compare airborne and grounded aircraft, average altitude and speed, and the most common countries of registration.

The app shows the latest available [OpenSky](https://opensky-network.org/) state vectors. Coverage varies by region. Registration country does not indicate departure or destination. Callsigns can be reused, and saved flights can leave the selected area.

<details>
<summary><b>Browse the other screens</b></summary>

| Choose an area | Search and sort | Followed flights |
| :---: | :---: | :---: |
| ![Area picker](docs/screens/area_picker.png) | ![Flight list](docs/screens/02-flights.png) | ![Followed flights](docs/screens/followed_flights.png) |

| Saved regions | Aviation glossary | Profile and units |
| :---: | :---: | :---: |
| ![Favourite areas](docs/screens/favourite_areas.png) | ![Glossary](docs/screens/aviation_glossary.png) | ![Settings](docs/screens/05-profile.png) |

[Launch](docs/screens/splash.png) · [Onboarding](docs/screens/onboarding.png) · [Sign in](docs/screens/01-login.png) · [Registration](docs/screens/sign_up.png) · [Password reset](docs/screens/forgot_password.png)

</details>

## Quick start

Use Flutter 3.41.9 with Dart 3.11.5, Git, and either the Android SDK or Chrome. Web development also requires Node.js 20 or newer.

~~~sh
git clone https://github.com/AsaadRami/skywatch.git
cd skywatch
flutter pub get
~~~

### Android

For a sideloadable preview, download the [APK](https://github.com/AsaadRami/skywatch/releases/download/v1.0.0-preview.1/SkyWatch-Android-Release.apk). This release-mode build uses a debug signing certificate for testing. For distribution, configure private signing in [build.gradle.kts](android/app/build.gradle.kts) and register the signing fingerprints in Firebase.

To run from source, start an emulator or connect a device, then run the following commands and select the Android target. Android contacts OpenSky directly.

~~~sh
flutter devices
flutter run
~~~

### Chrome

On Windows, double-click [run-skywatch.cmd](run-skywatch.cmd) after installing dependencies. It starts the local proxy and launches Chrome. If the Chrome debugger cannot attach, the script offers a web-server fallback.

For manual startup, keep these commands running in separate terminals from the repository root.

~~~sh
# Terminal 1 — local proxy
node tools/local_proxy/server.js
~~~

~~~sh
# Terminal 2 — Flutter
flutter run -d chrome --web-hostname=localhost --web-port=8765
~~~

Open [SkyWatch](http://localhost:8765) and check [proxy health](http://127.0.0.1:3001/health) if the map loads without flight data. A healthy proxy confirms the local service is running. OpenSky may still return no aircraft or rate-limit requests.

For hosted web deployments, configure a reachable proxy in [FlightsConfig](lib/features/flight_tracking/domain/repositories/flights_repository.dart). The default loopback address is for local development.

## Architecture

The map, list, details and statistics share a Riverpod flight snapshot. Opening details reads the current snapshot by ICAO24 without a separate aircraft request.

~~~mermaid
flowchart LR
    A[Area picker] --> B[Riverpod controller]
    B --> C[Flights repository]
    C --> D[Dio]
    D -->|Android| E[OpenSky]
    D -->|Web| F[Local proxy]
    F --> E
    B --> G[Map · List · Details · Statistics]
~~~

| Component | Responsibility |
| --- | --- |
| [App and routing](lib/app) | GoRouter session redirects, screen routes and shared theme |
| [Authentication](lib/features/authentication) | Email and Google sign-in, registration, password reset and profiles |
| [Flight data](lib/features/flight_tracking/data) | OpenSky parsing, caching by region and sharing concurrent requests |
| [Domain](lib/features/flight_tracking/domain) | Bounding boxes, flight measurements, glossary search and statistics |
| [Presentation](lib/features/flight_tracking/presentation) | Map markers, refresh scheduling, saved items and flight screens |
| [Tests](test) | Widget flows, fake repositories, parsing, sorting and request timing |

Refresh defaults to five minutes. Choose manual, two, five or ten minutes in Profile. Smaller areas and less frequent updates help conserve anonymous API credits. The map uses [OpenStreetMap](https://www.openstreetmap.org/copyright) tiles. Review the [tile usage policy](https://operations.osmfoundation.org/policies/tiles/) before deploying at scale.

## Firebase setup

For an independent installation, connect your own Firebase project with FlutterFire and regenerate the client configuration for Android and Web. Enable email/password and Google authentication, create a Firestore database and register the Android package `com.asaadrami.skywatch` with the relevant SHA fingerprints.

| Storage | Data |
| --- | --- |
| `users/{uid}` | Account profile and timestamps |
| `users/{uid}/following/{id}` | Normalized callsign or aircraft key |
| `users/{uid}/areas/{id}` | Named geographic bounds |
| SharedPreferences | Onboarding completion, units and refresh preferences |

Review [firestore.rules](firestore.rules) before deploying to your own project. Replace the placeholder below with its project ID. The command updates the target database's rules.

~~~sh
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
~~~

Area selection logs a `region_view` event. Register `region` as an event-scoped dimension in Analytics to compare region selections. The in-app Statistics screen uses aircraft observations from the current snapshot.

## Verification and builds

~~~sh
flutter analyze lib test
flutter test
node tools/local_proxy/server_test.mjs
flutter build apk --release
flutter build web --release
~~~

The proxy tests use a mocked upstream. Check live coverage separately. The Android build output is `build/app/outputs/flutter-apk/app-release.apk`.

---

Built by [Asaad Rami](https://github.com/AsaadRami) using [Flutter](https://flutter.dev/), [Firebase](https://firebase.google.com/) and the [OpenSky Network](https://opensky-network.org/).

# JobHub

JobHub is a Flutter job-search and recruitment app for job seekers and employers. Its Android builds support distinct development and production application IDs. Firebase Authentication, Firestore, and an Express API hosted with Firebase Functions provide the backend integrations.

## Features

- Email/password sign-in and registration with job-seeker and employer roles.
- Browse, search, view, and map nearby job listings.
- Submit applications and review application status.
- Employer vacancy management and applicant review.
- Job-seeker and employer profile screens.
- Saved jobs and notifications backed by Cloud Firestore.
- Local preferences for app appearance and settings.
- Employer-controlled messaging backed by the `/messages` REST API.
- AI job summaries (`POST /jobs/:jobId/summary`) and resume review (`POST /applications/resume-review`) backed by Groq on the server.

## Technology

- Flutter and Dart (`>=3.3.0 <4.0.0`).
- Riverpod for dependency injection and state management.
- `go_router` for navigation and route guards.
- Freezed models for immutable feature-domain data.
- Firebase Core, Authentication, and Cloud Firestore.
- Express on Firebase Cloud Functions (Node.js 20) and Firebase Admin SDK.
- REST API access via `package:http`; `shared_preferences` for local settings and cached job data.

## Architecture

Features are grouped by domain under `lib/features/`. Each feature separates presentation, domain models/repositories, and data sources/repository implementations. Shared networking, routing, providers, and theme code is under `lib/core/`.

```mermaid
flowchart TD
  UI[Flutter screens] --> RP[Riverpod providers]
  RP --> Repo[Feature repositories]
  Repo --> Auth[Firebase Auth]
  Repo --> Firestore[Cloud Firestore]
  Repo --> API[ApiClient / REST]
  Repo --> Local[Local preferences and job cache]
  API --> Express[Express API]
  Express --> Admin[Firebase Admin SDK]
  Admin --> Firestore
```

### Project structure

```text
job_hub/
├── android/                  # Android Gradle flavours, signing, icons, splash
│   └── app/src/
│       ├── main/             # Shared manifest, MainActivity channel, branding
│       └── production/       # Production google-services.json (jobhub-smny)
├── assets/images/            # Onboarding and auth illustrations
├── functions/                # Express REST API on Firebase Cloud Functions
│   └── src/                  # Routes, controllers, services, validators, tests
├── lib/
│   ├── core/                 # Config, network, providers, router, theme, widgets
│   └── features/             # Feature-first modules:
│       ├── applications/     # Job applications & AI resume review
│       ├── authentication/   # Auth screens, Firebase auth + backend sync
│       ├── employer/         # Employer profile, vacancies & applicants
│       ├── jobs/             # Listings, search, map & AI job summary
│       ├── messaging/        # Employer-controlled messaging via /messages
│       ├── notifications/    # Firestore-backed notifications
│       ├── profile/          # Job-seeker profile & CV screens
│       ├── saved_jobs/       # Firestore-backed saved jobs
│       └── settings/         # Local appearance & notification preferences
├── test/                     # Flutter unit/widget tests & firestore_rules/
├── firestore.rules           # Cloud Firestore security rules
├── firestore.indexes.json    # Cloud Firestore composite indexes
└── firebase.json             # Firebase CLI, FlutterFire, and emulator config
```

## Screenshots

| Welcome | Job Search | Job Details & AI Summary |
| --- | --- | --- |
| ![Welcome](docs/screenshots/welcome.png) | ![Job Search](docs/screenshots/job_search.png) | ![Job Details and AI Summary](docs/screenshots/job_details_ai.png) |

| Apply for Job | Employer Dashboard | Notifications |
| --- | --- | --- |
| ![Apply for Job](docs/screenshots/apply_job.png) | ![Employer Dashboard](docs/screenshots/employer_dashboard.png) | ![Notifications](docs/screenshots/notifications.png) |

## TA setup and verification

Follow the setup and verification steps below. Emulator test accounts should be created through the app while the Auth Emulator is running; do not use production accounts for local testing.

### Requirements and installation

- Flutter SDK with Dart 3.3 or later.
- Android SDK and JDK 17 for Android builds.
- Node.js 20 and npm for the Functions backend.
- Firebase CLI for local emulators and (when separately authorized) deployment.
- Java 11 or later for Firestore Emulator-based security-rule tests.

Install Flutter packages from the project root:

```bash
flutter pub get
```

Install backend and security-rule test dependencies:

```bash
cd functions && npm ci
cd ../test/firestore_rules && npm ci
```

## Firebase configuration

The existing production Android Firebase registration is for project `jobhub-smny` and package `com.smny.job_hub`. Its configuration is stored at:

```text
android/app/src/production/google-services.json
```

No development Firebase registration was available. To use a separate development Firebase project, register an Android app with package name `com.smny.job_hub.dev`, download its `google-services.json`, and put it at:

```text
android/app/src/development/google-services.json
```

Do not copy the production configuration into the development folder. The app uses the flavor-specific native Android Firebase configuration for non-emulator runs. When `USE_FIREBASE_EMULATORS=true` is enabled in development, it initializes Firebase and connects Auth to port `9099` and Firestore to port `8080`. Android Emulator access to host services uses `10.0.2.2`; physical devices need the host machine's reachable LAN address supplied through `FIREBASE_EMULATOR_HOST`.

The root `.env` file is not loaded by Flutter. Use Flutter `--dart-define` flags for client configuration. Keep `.env`, `functions/.env`, service account files, and signing files private.

## Backend setup

The Functions backend is in `functions/`; it exports the Express API as the Firebase HTTPS function `api`. The health route is `/health`. Authentication, profiles, jobs (including AI summary), employer vacancies, applications (including resume review), and messages are served through `/auth`, `/profile`, `/jobs`, `/employer`, `/applications`, and `/messages`.

Server-side AI endpoints (`POST /jobs/:jobId/summary` and `POST /applications/resume-review`) declare the Firebase Functions secret `GROQ_API_KEY` in `functions/index.js` (and optional `GROQ_MODEL`, defaulting to `openai/gpt-oss-20b`). Keep the real key in `functions/.env` locally (never committed) and configure it via Firebase Secrets before deploying to production.

Start the local Firebase Emulator Suite from the repository root:

```bash
npx firebase-tools emulators:start \
  --only auth,firestore,functions \
  --project jobhub-smny
```

The configured emulator ports are Auth `9099`, Functions `5001`, and Firestore `8080`; the Emulator UI is enabled by Firebase CLI. The Android emulator API base URL is:

```text
http://10.0.2.2:5001/jobhub-smny/us-central1/api
```

The API health check can be reached locally at `<API_BASE_URL>/health`. Authenticated routes require a Firebase ID token. The app does not load `API_BASE_URL` from `.env`.

### Backend tests and deployment preparation

Run API tests without deploying:

```bash
cd functions && npm test
```

Firestore security-rule tests are in `test/firestore_rules/` and require Java; their test runner starts/uses the Firestore Emulator.

Before any production deployment, a project owner must verify the Firebase project, billing and required APIs, IAM permissions, production environment configuration (including setting `GROQ_API_KEY` via Firebase Secrets), indexes, and rules. After explicit authorization, use Firebase CLI with the intended project selected and deploy only the reviewed resources, for example:

```bash
firebase use <authorized-project-id>
firebase functions:secrets:set GROQ_API_KEY
firebase deploy --only functions,firestore:rules,firestore:indexes
```

No backend is deployed by this repository setup or by the commands in this guide. Obtain the actual deployed HTTPS function URL from Firebase after deployment; do not assume the project or URL placeholder is live.

## Run Android flavors

### Development flavor

Start the Firebase emulators first, then run:

```bash
flutter run --flavor development \
  --dart-define=APP_ENV=development \
  --dart-define=USE_FIREBASE_EMULATORS=true
```

The development API URL defaults to the Android Emulator's local Functions endpoint above. For a physical device or a different backend, override it and, when needed, set `FIREBASE_EMULATOR_HOST`:

```bash
flutter run --flavor development \
  --dart-define=APP_ENV=development \
  --dart-define=USE_FIREBASE_EMULATORS=true \
  --dart-define=API_BASE_URL=http://<host-address>:5001/jobhub-smny/us-central1/api \
  --dart-define=FIREBASE_EMULATOR_HOST=<host-address>
```

Development builds without emulators require the development `google-services.json`.

### Production flavor

Production does not enable emulators. Supply the actual deployed API base URL; no production API URL is configured in this repository:

```bash
flutter run --flavor production \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://<deployed-api-base-url>
```

`API_BASE_URL` must be the base URL for the deployed `api` function, including any required function path. Production startup rejects emulator use, and API client construction fails clearly when the production URL has not been supplied.

## Build

Development debug APK:

```bash
flutter build apk --flavor development --debug \
  --dart-define=APP_ENV=development \
  --dart-define=USE_FIREBASE_EMULATORS=true
```

Production debug APK (real Firebase configuration; supply the deployed API URL to use API-backed screens):

```bash
flutter build apk --flavor production --debug \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://<deployed-api-base-url>
```

Production release App Bundle (requires locally configured release signing):

```bash
flutter build appbundle --release --flavor production \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://<deployed-api-base-url>
```

### Local Android release signing

No signing key or credentials are provided. Generate an upload key locally only when ready to manage it securely:

```bash
keytool -genkeypair -v \
  -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias jobhub
```

Create `android/key.properties` locally (it is ignored by Git) and set `storeFile`, `keyAlias`, `storePassword`, and `keyPassword`. For example, `storeFile=upload-keystore.jks` is resolved relative to the Android project directory. Keep both the keystore and properties file backed up securely; never commit or share the passwords or private key. Without `android/key.properties`, debug builds remain available and release builds are not signed with a debug key.

## Testing and analysis

```bash
flutter analyze
flutter test
cd functions && npm test
cd ../test/firestore_rules && npm test
```

Unit and widget tests use test doubles where appropriate. Run on a real Android device to validate Firebase configuration, emulator/network host access, location permissions, splash/icon rendering, and release behavior.

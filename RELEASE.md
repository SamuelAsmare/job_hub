# JobHub Release Readiness

This checklist separates completed implementation from verification outcomes, blockers, manual configuration, deployment, and real-device testing. Items are checked only when backed by evidence from the workspace.

## Completed implementation

- [x] Development (`com.smny.job_hub.dev` / `JobHub Dev`) and production (`com.smny.job_hub` / `JobHub`) Android flavors use the `env` dimension.
- [x] `MainActivity.kt` reports the active flavor through the `com.smny.job_hub/environment` MethodChannel, and `AppEnvironment.validate()` rejects mismatched `APP_ENV` values or emulator use in production.
- [x] Android release signing reads `android/key.properties` only when present; debug builds do not require signing credentials, and release builds are never signed with a debug key.
- [x] `.gitignore` excludes `android/key.properties`, `*.jks`, `*.keystore`, `.env`, and service account JSON files.
- [x] Production Firebase Android configuration is placed at `android/app/src/production/google-services.json` (`jobhub-smny` / `com.smny.job_hub`). No development config was fabricated.
- [x] Production API configuration defaults to `https://jobhub-api-tbr4.onrender.com` and supports `--dart-define=API_BASE_URL=...` overrides (with 90-second request timeouts for cold starts).
- [x] `android/app/src/main/AndroidManifest.xml` declares `android.permission.INTERNET` so release builds have network access (cleartext traffic remains restricted to `debug/AndroidManifest.xml`).
- [x] `AiSummaryRepositoryImpl` strips trailing slashes from `baseUrl` before appending `/jobs/:jobId/summary`.
- [x] Unused legacy `useFirebaseEmulators` and `emulatorHost` constants were removed from `lib/main.dart`.
- [x] Android JobHub launcher icon, branded launch screen, and `pubspec.yaml` version (`1.0.0+1`) are configured.
- [x] Active feature providers use real implementations: auth, jobs (REST + local cache), applications (remote datasource wired), employer, profile, saved jobs (Firestore), notifications (Firestore), settings (SharedPreferences), messaging (`MessageRemoteRepository` -> `/messages`), AI job summary (`/jobs/:jobId/summary`), and resume review (`/applications/resume-review`).
- [x] `README.md` documents architecture, project structure, setup, flavours, Firebase/backend instructions, tests, and deployment preparation.

## Passed verification

- [x] `flutter pub get` (succeeded).
- [x] `flutter analyze` (`No issues found!`).
- [x] `flutter test` (332 tests passed).
- [x] `cd functions && npm ci && npm test` (85 tests passed across 12 suites, including `/health`, `/auth`, `/profile`, `/employer`, `/jobs`, `/applications`, `/messages`, AI summary, resume review, and resume text extraction).
- [x] `cd test/firestore_rules && npm test` (17 tests passed against the Firestore Emulator).

## Failed verification

- [ ] None after reinstalling backend dependencies. (An initial `cd functions && npm test` run before `npm ci` failed 1 test in `resume_text_extraction.test.js` due to the missing `jszip` dev dependency; resolved by `npm ci`, now 85/85 passing.)

## Blocked verification

- [ ] `flutter build apk --flavor development --debug --dart-define=APP_ENV=development --dart-define=USE_FIREBASE_EMULATORS=true` — blocked before Gradle task execution because `gradle-9.3.1-all.zip` (~200 MB) is still partially downloaded (51 MB in `~/.gradle/wrapper/dists/gradle-9.3.1-all/`).
- [ ] `flutter build apk --flavor production --debug --dart-define=APP_ENV=production --dart-define=API_BASE_URL=...` — blocked by the same incomplete Gradle 9.3.1 wrapper download (and requires a production `API_BASE_URL` for runtime API calls).
- [ ] Signed production release build (`flutter build appbundle --release --flavor production ...`) — blocked because no local signing keystore or `android/key.properties` exists.

## Not-yet-performed manual tasks

- [x] Development Android app (`com.smny.job_hub.dev`) registered in Firebase and configured at `android/app/src/development/google-services.json`.
- [x] Deployed production API base URL configured (`https://jobhub-api-tbr4.onrender.com`, `GET /health` returns 200).
- [ ] Set `GROQ_API_KEY` (and optional `GROQ_MODEL`, defaulting to `openai/gpt-oss-20b`) in local `functions/.env` for local testing of AI summary and resume review.
- [x] Genuine app screenshots added under `docs/screenshots/` and linked in `README.md`.
- [ ] Run development and production debug APK builds once Gradle 9.3.1 finishes downloading.

## Production deployment requirements

- [x] Production Firebase project (`jobhub-smny`) confirmed, with `firestore:rules` and `firestore:indexes` deployed.
- [x] Express REST backend deployed to Render (`https://jobhub-api-tbr4.onrender.com`, `GET /health` returns 200) and configured as the production default in `AppEnvironment`.
- [x] Deployed production API base URL documented in `README.md` (`--dart-define=API_BASE_URL=https://jobhub-api-tbr4.onrender.com`).
- [ ] Optional: configure `GROQ_API_KEY` in Render environment variables if live Groq responses are preferred over the bounded deterministic fallback.
- [ ] Smoke-test `/health`, `/auth`, `/profile`, `/jobs`, `/jobs/:jobId/summary`, `/employer`, `/applications`, `/applications/resume-review`, and `/messages` against the deployed environment from a physical device.

## Signing and real-device testing requirements

- [ ] Generate or obtain the approved upload keystore locally (for example, `android/upload-keystore.jks`) and keep it out of Git.
- [ ] Create ignored `android/key.properties` locally with `storeFile`, `keyAlias`, `storePassword`, and `keyPassword`.
- [ ] Verify `JobHub Dev` (`com.smny.job_hub.dev`) and `JobHub` (`com.smny.job_hub`) install cleanly with distinct branding and Firebase separation on physical Android hardware.
- [ ] Verify sign-in, registration, API requests, Firestore access, location permissions, splash screen, launcher icon, messaging permissions/delivery, AI summary, and resume review end-to-end.
- [ ] Verify the signed release build has working network access and never connects to local emulators.

## Known notes

- `test/firestore_rules` previously reported npm audit advisories (25 moderate, 9 high, 1 critical); no automatic remediation was run.
- `AppSessionState.sampleJobSeeker()` in `lib/core/providers/app_providers.dart` and unused sample/local files (`AuthLocalDataSource`, `sample_users.dart`, `sample_jobs.dart`, `MessageRepositoryImpl`) are not wired into active Riverpod providers.
- Existing `flutter_map` deprecation infos reported in an earlier snapshot are no longer present (`flutter analyze` reports `No issues found!`).

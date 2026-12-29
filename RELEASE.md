# JobHub Release Readiness

This checklist records implementation separately from validation, manual setup, deployment, and device testing. A checked item is complete only when the stated evidence exists.

## Implemented

- [x] Development (`com.smny.job_hub.dev`) and production (`com.smny.job_hub`) Android flavors use the `env` dimension and distinct launcher labels.
- [x] Android release signing reads `android/key.properties` only when present; a missing file does not prevent debug builds or configure release to use the debug key.
- [x] The existing Firebase Android configuration is assigned to the production flavor. Emulator use is opt-in and rejected unless `APP_ENV=development`.
- [x] Production API configuration has no emulator URL fallback and requires `API_BASE_URL`.
- [x] Android JobHub launcher artwork and a branded launch screen are configured.
- [x] README documents architecture, local development, tests, configuration, and deployment preparation.
- [x] Application reads use the authenticated backend implementation when the production Riverpod provider supplies the remote data source. Local-only repository behavior remains available to tests.
- [x] Messaging uses `MessageRemoteRepository` backed by the authenticated `/messages` Express routes; AI job summary (`POST /jobs/:jobId/summary`) and resume review (`POST /applications/resume-review`) routes are implemented with `GROQ_API_KEY` declared as a Firebase Functions secret.

## Tested

- [x] `flutter pub get` (succeeded).
- [x] `flutter analyze` (`No issues found!`).
- [x] `flutter test` (332 tests passed).
- [x] `cd functions && npm ci && npm test` (85 tests passed across 12 suites, including health, authentication, jobs, employer, profile, applications, messaging, AI summary, resume review, and resume text extraction).
- [x] Firestore security-rule test suite (17 tests passed with the emulator).
- [ ] Android Gradle configuration and development debug APK build (blocked before Gradle task execution: the Gradle 9.3.1 wrapper download reached 50 MB after 180s and was canceled).
- [ ] Android production debug APK build (not run because the same Gradle 9.3.1 wrapper download is required).
- [ ] Production release signing build (not run; no local signing key or `android/key.properties` exists).

## Requires manual configuration

- [ ] Register the development Firebase Android app as `com.smny.job_hub.dev` and place its downloaded file at `android/app/src/development/google-services.json`. Do not reuse the production Firebase file.
- [ ] Supply the actual production API base URL via `--dart-define=API_BASE_URL=...`; no deployed URL is configured in this repository.
- [ ] For local API-backed development, start the Firebase Auth, Firestore, and Functions emulators. For physical Android devices, configure reachable host addresses.
- [ ] Configure `GROQ_API_KEY` (and optional `GROQ_MODEL`, defaulting to `openai/gpt-oss-20b`) in local `functions/.env` for local testing of AI summary and resume review.
- [ ] Generate or obtain an approved signing key and configure the ignored `android/key.properties` file locally. Keep the keystore and credentials secure.

## Requires deployment

- [ ] An authorized owner must confirm the production Firebase project, billing, APIs, IAM permissions, rules, indexes, and runtime configuration.
- [ ] Configure the production `GROQ_API_KEY` secret via `firebase functions:secrets:set GROQ_API_KEY` before deploying Functions.
- [ ] Deploy Functions, Firestore rules, and indexes only after explicit authorization.
- [ ] Record and verify the actual HTTPS URL for the deployed `api` function and set it as production `API_BASE_URL`.
- [ ] Smoke-test `/health`, authentication, jobs, employer, profile, applications, `/messages`, `/jobs/:jobId/summary`, and `/applications/resume-review` against the deployed environment.

## Requires real-device testing

- [ ] Verify development and production app IDs/labels and Firebase separation on Android hardware.
- [ ] Verify sign-in, registration, API requests, Firestore access, location permissions, splash screen, and launcher icon.
- [ ] Verify employer-controlled messaging permissions, message delivery, AI job summary, and resume review end-to-end against a running backend.
- [ ] Verify release behavior with the approved signing key and confirm release builds never use emulator endpoints.

## Known validation notes

- Before running `npm ci` in `functions/`, `functions/test/resume_text_extraction.test.js` failed because the newly merged `jszip` dev dependency was missing from `node_modules`. Reinstalling with `npm ci` resolved it (85/85 passing).
- Installing the Firestore rules test dependencies previously reported npm audit advisories (25 moderate, 9 high, 1 critical). No automatic dependency remediation was run.
- Android builds require downloading `gradle-9.3.1-all.zip` (~200 MB); it progressed slowly (41 MB -> 50 MB in 3 minutes) and was canceled before task execution. Run the Android APK builds once the wrapper download finishes on a faster connection.

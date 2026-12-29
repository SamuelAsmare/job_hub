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

## Tested

- [ ] `flutter pub get` (not run; no dependency manifest changes were made).
- [ ] Full `flutter analyze` (reports two existing deprecation infos in `nearby_jobs_map_screen.dart`; changed Dart files analyze cleanly).
- [x] `flutter test` (218 tests passed).
- [x] `cd functions && npm test` (71 tests passed, including health, authentication, and jobs endpoints).
- [x] Firestore security-rule test suite (17 tests passed with the emulator).
- [ ] Android Gradle configuration and development debug APK build (blocked before Gradle task execution: the Gradle 9.3.1 wrapper download remained incomplete and was stopped).
- [ ] Android production debug APK build (not run because the same wrapper download is required).
- [ ] Production release signing build (not run; no local signing key or `android/key.properties` exists).

## Requires manual configuration

- [ ] Register the development Firebase Android app as `com.smny.job_hub.dev` and place its downloaded file at `android/app/src/development/google-services.json`. Do not reuse the production Firebase file.
- [ ] Supply the actual production API base URL via `--dart-define=API_BASE_URL=...`; no deployed URL is configured in this repository.
- [ ] For local API-backed development, start the Firebase Auth, Firestore, and Functions emulators. For physical Android devices, configure reachable host addresses.
- [ ] Generate or obtain an approved signing key and configure the ignored `android/key.properties` file locally. Keep the keystore and credentials secure.

## Requires deployment

- [ ] An authorized owner must confirm the production Firebase project, billing, APIs, IAM permissions, rules, indexes, and runtime configuration.
- [ ] Deploy Functions, Firestore rules, and indexes only after explicit authorization.
- [ ] Record and verify the actual HTTPS URL for the deployed `api` function and set it as production `API_BASE_URL`.
- [ ] Smoke-test `/health`, authentication, jobs, employer, profile, and application endpoints against the deployed environment.

## Requires real-device testing

- [ ] Verify development and production app IDs/labels and Firebase separation on Android hardware.
- [ ] Verify sign-in, registration, API requests, Firestore access, location permissions, splash screen, and launcher icon.
- [ ] Verify release behavior with the approved signing key and confirm release builds never use emulator endpoints.
- [ ] Messaging currently uses an in-memory repository and is not production-ready; implement and validate a backend integration before release if messaging is in scope.

## Known validation notes

- Installing the Firestore rules test dependencies reported 35 npm audit advisories (25 moderate, 9 high, 1 critical). No automatic dependency remediation was run.
- Full-project analysis reports two existing `flutter_map` deprecation infos in `nearby_jobs_map_screen.dart`; changed Dart files analyze cleanly.

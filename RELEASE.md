# Release Checklist — JobHub (Milestone 2 First Pass)

## Passing
- [x] `flutter analyze --fatal-infos` passes with zero errors, warnings, or infos.
- [x] `flutter test` passes all unit, repository, integration, and widget tests (216/216).
- [x] `cd functions && npm test` passes all Express API & middleware tests (71/71).
- [x] `cd test/firestore_rules && npm test` passes all Firestore security rules tests (17/17).
- [x] `.gitignore` excludes `.env`, `.env.*`, `*serviceAccount*.json`, `firebase-adminsdk-*.json`, and `node_modules/`.
- [x] `.env.example` and `functions/.env.example` contain placeholder values only.
- [x] `README.md` documents prerequisites, environment setup, Firebase Emulator usage, and verification commands.

## Not Yet Passing (Planned for Final Submission)
- [ ] Signed Android release keystore (`android/key.properties`) and release APK/AAB build verification (`flutter build appbundle --release`).
- [ ] Production Cloud Functions deployment URL configured and smoke-tested (Milestone 2 uses Firebase Emulator Suite).
- [ ] App icon, splash screen, and store metadata finalized.
- [ ] End-to-end manual QA on a physical Android device in release mode.

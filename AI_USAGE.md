# AI Usage — JobHub (Milestone 2)

## 1. Summary of Team AI Usage

- **Natnael Tigistu (`@NatnaelTigistu`)**: Used AI (Google Antigravity / Gemini) for **code generation under strict supervision/provision** (including Firebase configuration, Firestore security rules & tests, Employer backend & Flutter REST integration, cross-feature integration checks, and Milestone 2 documentation). Every generated file was manually reviewed, tested against the full test suites (`flutter analyze --fatal-infos`, `flutter test`, `functions/` `npm test`, `test/firestore_rules/` `npm test`), and audited by an independent verification pass.
- **Samuel Asmare (`@SamuelAsmare`)**: Did **not** use AI for code generation; used AI only for **reviewing his work** (checking architecture, edge cases, and contract alignment).
- **Melkamu Tsegaye (`@Melk77`)**: Did **not** use AI for code generation; used AI only for **reviewing his work** (checking queries, local caching logic, and tests).
- **Yadelew Zemene (`@Yadelew-zemene`)**: Did **not** use AI for code generation; used AI only for **reviewing his work** (checking auth/profile validation and test cases).

## 2. File-Level AI Usage Record (Milestone 2)

| Area / Files | Member | Tool | Purpose | AI-Use Level | Verification |
| --- | --- | --- | --- | --- | --- |
| `firebase.json`, `firestore.rules`, `firestore.indexes.json`, `.env.example`, `test/firestore_rules/*` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Firebase setup, Firestore rules, composite indexes, and rules unit tests | Code generation under strict supervision | Ran `cd test/firestore_rules && npm test` (17/17 passing) and audited against `docs/CONTRACT.md` |
| `functions/src/routes/employers.routes.js`, `controllers/employers.controller.js`, `services/employers.service.js`, `validators/employers.validator.js`, `functions/test/employers.test.js` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Employer REST endpoints, ownership checks, batch job sync, and backend tests | Code generation under strict supervision | Ran `cd functions && npm test` (all employer & E2E tests passing) |
| `lib/features/employer/*`, `test/features/employer/*`, `functions/src/*profile*`, `lib/features/profile/data/datasources/profile_remote_data_source.dart`, `test/integration/applicants_profile_integration_test.dart` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Employer REST integration, JSON mappers, screen states, and `GET /profile/seeker/:userId` cross-feature fix | Code generation under strict supervision | Ran `flutter analyze --fatal-infos` (0 issues) and `flutter test` (216/216 passing) |
| `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md` | `@NatnaelTigistu` | Antigravity (Gemini) | Draft and format Milestone 2 setup docs, checklists, and QA report | Code/doc generation under strict supervision | Verified commands on Flutter `3.47.7` and audited git status/tags |
| Core, Auth/Profile/Settings, Jobs/SavedJobs/Notifications, Applications | `@SamuelAsmare`, `@Melk77`, `@Yadelew-zemene` | General AI assistants | Reviewing self-written code, checking edge cases, and verifying error handling | Review only (no code generation) | Peer-reviewed via PRs and verified with `flutter test` and `npm test` |

## 3. Responsible Use & Oral Check Readiness

- No real credentials, `.env` secrets, or Firebase service account keys were committed or shared.
- Each team member is responsible for tracing, explaining, and modifying their assigned code during the individual oral assessment.

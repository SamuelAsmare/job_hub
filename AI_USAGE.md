# AI Usage — JobHub (Milestone 2)

## 1. Summary of Team AI Usage

All team members (**Natnael Tigistu (`@NatnaelTigistu`)**, **Samuel Asmare (`@SamuelAsmare`)**, **Melkamu Tsegaye (`@Melk77`)**, and **Yadelew Zemene (`@Yadelew-zemene`)**) used AI assistants for **code generation only after providing specific technical guidelines** (based on `docs/CONTRACT.md` and feature specifications), **under strict supervision/provision**, and **strictly reviewed** every generated change before committing and merging.

## 2. File-Level AI Usage Record (Milestone 2)

| Area / Files | Member | Tool | Purpose | AI-Use Level | Verification |
| --- | --- | --- | --- | --- | --- |
| `firebase.json`, `firestore.rules`, `firestore.indexes.json`, `.env.example`, `test/firestore_rules/*` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Firebase setup, Firestore rules, composite indexes, and rules unit tests from `docs/CONTRACT.md` guidelines | Guided code generation under strict provision & review | Ran `cd test/firestore_rules && npm test` (17/17 passing), strict code review, and peer PR review |
| `functions/src/routes/employers.routes.js`, `controllers/employers.controller.js`, `services/employers.service.js`, `validators/employers.validator.js`, `functions/test/employers.test.js` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Employer REST endpoints, ownership checks, batch job sync, and backend tests from contract guidelines | Guided code generation under strict provision & review | Ran `cd functions && npm test` (all employer & E2E tests passing) and peer PR review |
| `lib/features/employer/*`, `test/features/employer/*`, `functions/src/*profile*`, `lib/features/profile/data/datasources/profile_remote_data_source.dart`, `test/integration/applicants_profile_integration_test.dart` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Employer REST integration, JSON mappers, screen states, and `GET /profile/seeker/:userId` cross-feature fix | Guided code generation under strict provision & review | Ran `flutter analyze --fatal-infos` (0 issues) and `flutter test` (216/216 passing) |
| `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md` | `@NatnaelTigistu` | Antigravity (Gemini) | Draft Milestone 2 setup docs, checklists, and QA report from verified command outputs | Guided generation under strict provision & review | Verified commands on Flutter `3.47.7`, clean-clone test, and git audit |
| `functions/src/app.js`, `middleware/*`, `lib/core/network/*`, `lib/features/applications/*`, `functions/src/routes/applications.routes.js` | `@SamuelAsmare` | AI Coding Assistants | Generate Express foundation, core HTTP client/error mapping, and Applications backend & Flutter integration from strict contract guidelines | Guided code generation under strict provision & review | Strict manual review, peer PR review, `flutter test`, and `functions/` `npm test` |
| `lib/features/jobs/*`, `lib/features/saved_jobs/*`, `lib/features/notifications/*`, `functions/src/routes/jobs.routes.js` | `@Melk77` | AI Coding Assistants | Generate Jobs REST/cache integration, Firestore SavedJobs/Notifications repositories, and tests from strict guidelines | Guided code generation under strict provision & review | Strict manual review, peer PR review, `flutter test`, and `functions/` `npm test` |
| `lib/features/authentication/*`, `lib/features/profile/*`, `lib/features/settings/*`, `functions/src/routes/auth.routes.js`, `profile.routes.js` | `@Yadelew-zemene` | AI Coding Assistants | Generate Firebase Auth, Seeker Profile, Settings persistence, and backend auth/profile endpoints from strict guidelines | Guided code generation under strict provision & review | Strict manual review, `flutter test`, and `functions/` `npm test` |

## 3. Responsible Use & Oral Check Readiness

- No real credentials, `.env` secrets, or Firebase service account keys were committed or shared.
- Every AI-assisted change was produced under strict supervision against `docs/CONTRACT.md`, strictly reviewed by the author, and verified with automated tests.
- Each team member is responsible for tracing, explaining, and modifying their assigned code during the individual oral assessment.

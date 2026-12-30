# AI Usage — JobHub (Final Submission)

## 1. Summary of Team AI Usage

All team members (**Natnael Tigistu (`@NatnaelTigistu`)**, **Samuel Asmare (`@SamuelAsmare`)**, **Melkamu Tsegaye (`@Melk77`)**, and **Yadelew Zemene (`@Yadelew-zemene`)**) used AI assistants for **guided code generation, test scaffolding, and documentation drafting** based on `docs/CONTRACT.md` and feature specifications, **under strict team review**. Every generated change was inspected, adapted to project conventions, and verified with automated tests before committing and merging.

## 2. File-Level AI Usage Record (Milestone 2 & Final Phase)

| Area / Files | Member | Tool | Purpose | AI-Use Level | Verification |
| --- | --- | --- | --- | --- | --- |
| `firebase.json`, `firestore.rules`, `firestore.indexes.json`, `.env.example`, `test/firestore_rules/*` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Firebase setup, Firestore rules, composite indexes, and rules unit tests from `docs/CONTRACT.md` | Guided generation under review | `cd test/firestore_rules && npm test` (17/17 passing) and peer PR review |
| `functions/src/routes/employers.routes.js`, `controllers/employers.controller.js`, `services/employers.service.js`, `validators/employers.validator.js`, `functions/test/employers.test.js` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Employer REST endpoints, ownership checks, batch job sync, and backend tests | Guided generation under review | `cd functions && npm test` and peer PR review |
| `lib/features/employer/*`, `test/features/employer/*`, `functions/src/*profile*`, `lib/features/profile/data/datasources/profile_remote_data_source.dart`, `test/integration/*` | `@NatnaelTigistu` | Antigravity (Gemini) | Generate Employer REST integration, JSON mappers, screen states, `GET /profile/seeker/:userId`, and `US1`–`US7` integration tests | Guided generation under review | `flutter analyze --fatal-infos` (0 issues) and `flutter test` |
| `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, `docs/JobHub_Presentation.pptx` | `@NatnaelTigistu` | Antigravity (Gemini) | Draft and update setup docs, rubric self-score, checklists, and 8-slide final presentation from verified outputs | Guided generation under review | Verified all counts on Flutter `3.47.7` and Node `20` |
| `functions/src/app.js`, `middleware/*`, `lib/core/network/*`, `lib/features/applications/*`, `functions/src/routes/applications.routes.js`, `functions/src/services/supabase_storage.service.js` | `@SamuelAsmare` | AI Coding Assistants | Express foundation, HTTP client/error mapping, Applications endpoints, resume review, deadlines, and Supabase Storage CV uploads/signed URLs | Guided generation under review | Manual review, peer PR review, `flutter test`, and `functions/` `npm test` |
| `android/app/build.gradle.kts`, `lib/core/config/app_environment.dart`, `RELEASE.md` | `@SamuelAsmare` | AI Coding Assistants | Configure `development`/`production` flavours, release signing, and production environment validation | Guided generation under review | Verified `app-production-release.apk` build and `AppEnvironment.validate()` tests |
| `lib/features/jobs/*`, `lib/features/saved_jobs/*`, `lib/features/notifications/*`, `functions/src/routes/jobs.routes.js`, `test/accessibility_layout_test.dart` | `@Melk77` | AI Coding Assistants | Jobs REST/cache integration, geolocation permissions, Firestore SavedJobs/Notifications repositories, and responsive/contrast tests | Guided generation under review | Manual review, peer PR review, `flutter test`, and `functions/` `npm test` |
| `lib/features/authentication/*`, `lib/features/profile/*`, `lib/features/settings/*`, `functions/src/routes/auth.routes.js`, `profile.routes.js`, `job_summary.routes.js` | `@Yadelew-zemene` | AI Coding Assistants | Firebase Auth, Seeker Profile, Settings persistence, and Groq-backed AI job summary with consent and fallback | Guided generation under review | Manual review, `flutter test`, and `functions/` `npm test` |
| `test/unit/auth_provider_test.dart`, `test/widget/welcome_screen_test.dart`, `test/features/messaging/presentation/*`, `test/features/jobs/presentation/*`, `test/accessibility_layout_test.dart` | `@NatnaelTigistu` | Antigravity (Gemini) | Add unit tests, loading/data/empty/error widget tests, and Flutter `meetsGuideline` accessibility checks | Guided generation under review | `flutter analyze --fatal-infos` (0 issues) and `flutter test --coverage` (371/371 passing, 75.63% coverage) |

## 3. Responsible Use & Oral Check Readiness

- AI tools were used for **guided code generation, test scaffolding, and documentation drafting** under strict human supervision; all architectural and implementation decisions were made and reviewed by team members.
- The final verification run passed `flutter analyze --fatal-infos` with **0 issues**, `flutter test --coverage` with **371/371 passing tests** (**75.63%** non-generated line coverage), and `cd functions && npm test` with **90/90 passing tests across 12 suites**.
- No secrets, API keys, keystores, or private user data were shared with AI tools.
- Each team member is responsible for understanding, explaining, testing, and maintaining their contributions during the individual oral assessment.

## 4. Final AI Feature Contribution (Job Summary & Resume Review)

- AI assistance was used to draft and refine the Express summary and resume-review endpoints (`POST /jobs/:jobId/summary` and `POST /applications/resume-review`), Flutter repository/provider/card widgets, automated tests, and `AI_FEATURE.md` / `DECISIONS.md`.
- `POST /jobs/:jobId/summary` verifies Firebase ID tokens, loads the authoritative open job document directly from Firestore by `jobId` (ignoring any client-supplied text and returning `404` for missing or closed jobs), and calls Groq with a bounded deterministic fallback when the provider is unavailable.
- `POST /applications/resume-review` extracts text from uploaded PDF/DOCX resumes (or pasted text) after explicit user consent and returns structured strengths, improvements, and job-specific tips.
- Both features enforce explicit consent before sending data and display a visible AI disclosure label in the UI.
- **AI-use level:** Level 3 (AI-assisted implementation with human review and project-specific adaptation).
- **Verification:** `cd functions && npm test` passes all 90 backend tests (including AI summary, resume review, and PDF/DOCX extraction suites) and `flutter test` passes all 371 Flutter tests.

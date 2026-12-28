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

- AI tools were used for recommendations, explanations, and guidance, not for generating project source code.
- All implementation decisions and code changes were made and reviewed by team members.
- The team verified the implementation using `flutter analyze --fatal-infos` and `flutter test`.
- The final test run completed successfully with **132 passing tests**.
- Static analysis completed with **no issues found**.
- No secrets, credentials, or private user data were intentionally shared with AI tools.
- Each team member is responsible for understanding, explaining, testing, and maintaining their contributions during the individual oral assessment.

## 4. Milestone 2 AI feature contribution

- AI assistance was used to draft and refine the new Express summary endpoint, Flutter repository/provider/card, automated tests, and `AI_FEATURE.md` / `DECISIONS.md`. The author remains responsible for reviewing and understanding each change.
- The implementation was adapted to the repository's actual structure: this checkout had no Express source, no `functions/package.json`, and no Flutter REST client. The existing jobs are local sample data and authentication is local; the endpoint therefore verifies Firebase ID tokens and receives the displayed job fields in its request.
- An integration limitation found during implementation is that server-side closed-job validation cannot be authoritative until the endpoint reads the Firestore job document. `AI_FEATURE.md` documents this before production use.
- The upstream service failure path uses a deterministic fallback. A visible UI note marks the fallback and the card always discloses AI-generated content.
- **AI-use level:** Level 3 (AI-assisted implementation with human review and project-specific adaptation).
- **Verification:** `node --test` in `functions/` passed all 5 backend tests. The targeted Flutter repository and widget test command passed all 7 tests, covering token/auth behavior, server/offline failures, consent accepted/refused, disclosure, loading, and retry.

## 5. Responsible Use of AI

AI tools served as learning and development assistants rather than replacements for team members' work. They helped the team understand technical concepts, evaluate different approaches, solve problems, and make informed development decisions. The team remained responsible for the implementation, verification, and final results.

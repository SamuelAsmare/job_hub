# JobHub — Milestone 2 Report

## 1. Project Status

Milestone 2 delivers durable local persistence, the Express REST backend in `functions/`, Firebase Authentication, Cloud Firestore integration (`savedJobs` and `notifications`), security rules & composite indexes, repository/widget/backend/rules test suites, and TA setup documentation.

### Done
- **Local persistence across restarts**:
  - `SettingsRepositoryImpl` persists `AppSettings` (including theme mode) via `shared_preferences`.
  - `JobLocalDataSource` persists cached job listings and recent searches via `sqflite` / `shared_preferences`.
- **Express REST Web Service (`functions/src/`) & Flutter `ApiClient`**:
  - Express app (`functions/src/app.js`) with `auth.middleware.js`, `error.middleware.js`, and routers for `/auth`, `/profile`, `/jobs`, `/employer`, and `/applications`.
  - Core `ApiClient` (`lib/core/network/api_client.dart`) attaches Firebase ID tokens, unwraps `{ success, data, meta }`, and maps HTTP/network errors to typed `ApiException` (`ApiErrorType`).
  - Explicit DTO/mappers and loading/error/empty UI states across `authentication`, `profile`, `jobs`, `employer`, and `applications`.
- **Firebase Auth & Cloud Firestore**:
  - `AuthFirebaseDataSource` + `appSessionProvider` synced with Firebase Auth and `GET /auth/me`.
  - `SavedJobRepository` and `NotificationRepository` connected directly to Cloud Firestore with `firestore.rules` enforcing `request.auth != null` and `uid` ownership, plus 9 compound indexes in `firestore.indexes.json`.
- **Cross-feature integration**:
  - `ApplicantsScreen` works end-to-end with `ApplicationRepository` (`GET /applications/job/:jobId`, `PATCH /applications/:applicationId/status`) and `GET /profile/seeker/:userId`.

### Not Done Yet
- **AI Job-Description Summary (US3)**: Planned for Final Submission (Week 14).
- **Real-time Messaging Persistence (US8)**: `conversations` and `messages` remain local/in-memory in Milestone 2.
- **Deployed Cloud Functions**: Tested locally via Firebase Emulator Suite (`--no-card` Firebase rule).
- **Final Release & Accessibility Polish**: First-pass checklists added in `RELEASE.md`, `PRIVACY.md`, and `ACCESSIBILITY.md`.

---

## 2. Team Contributions & GitHub Review Record (Milestone 2)

| Member | GitHub | PRs Authored | PRs Reviewed / Merged |
| --- | --- | --- | --- |
| Natnael Tigistu | `@NatnaelTigistu` | PR #18 (`chore/natnael-firebase-setup`), PR #19 (`feat/natnael-employer`), PR 8 (`chore/natnael-m2-verification`) | Reviewed/merged PR #24 (`feat/melkamu-jobs-saved-notifications`), PR #25 (`feat/samuel-applications`) |
| Samuel Asmare | `@SamuelAsmare` | PR #17 (`docs/milestone2-contract`), PR #20 (`feat/samuel-backend-foundation`), PR #21 (`feat/samuel-flutter-core`), PR #25 (`feat/samuel-applications`) | Reviewed/merged PR #18 (`chore/natnael-firebase-setup`), PR #19 (`feat/natnael-employer`) |
| Melkamu Tsegaye | `@Melk77` | PR #24 (`feat/melkamu-jobs-saved-notifications`) | Reviewed/merged PR #20 (`feat/samuel-backend-foundation`), PR #21 (`feat/samuel-flutter-core`) |
| Yadelew Zemene | `@Yadelew-zemene` | PR #22 (`feat/yadelew-auth-profile-settings`) | Reviewed PR #22 (`feat/yadelew-auth-profile-settings` — note: self-merged on GitHub; all other PRs merged by another member) |

---

## 3. Milestone 2 Self-Score (Mini-Rubric)

> Note: Oral check points (3 points) are scored by the TA during the lab check and are not claimed below.

| Criterion | Max | Self-Score | Evidence |
| --- | ---: | ---: | --- |
| Local persistence correct across restarts | 2 | 2 | `SettingsRepositoryImpl` (`shared_preferences`) and `JobLocalDataSource` (`sqflite`) persist settings, cached jobs, and recent searches across app restarts. |
| REST and Firebase sources each behind an interface; error and loading states handled | 2 | 2 | `AuthRepository`, `JobSeekerProfileRepository`, `JobRepository`, `EmployerRepository`, and `ApplicationRepository` use `ApiClient`/`ApiException`, while `SavedJobRepository` and `NotificationRepository` use Cloud Firestore behind repository interfaces with loading, error, and empty UI states. |
| Data-layer and flow tests passing | 2 | 2 | All 216 Flutter tests, 71 Express backend tests, and 17 Firestore security rules tests pass with 0 failures. |
| README setup steps work on a TA's machine | 1 | 1 | `README.md` documents exact Flutter/Dart (`>=3.3.0 <4.0.0`) and Node.js (`20`) versions, `.env.example` copying, Firebase Emulator ports, `--dart-define=API_BASE_URL`, test accounts, and all verification commands. |
| Individual oral check (recorded per member) | 3 | — | Scored by the TA in the lab after the deadline (not claimed). |
| **Total (excluding oral check)** | **7** | **7** | All implementation, persistence, test, and setup criteria verified on Flutter `3.47.7`. |

---

## 4. One Thing We Will Change Before Final Submission

Before Final Submission, we will implement the backend-mediated **AI Job-Description Summary (US3)** and persistent **Real-Time Messaging (US8)**, and complete the remaining items in `RELEASE.md`, `PRIVACY.md`, and `ACCESSIBILITY.md` (including semantic labels, contrast verification, and signed release builds).

---

## 5. Verification Command Outputs (`Flutter 3.47.7`)

### `flutter pub get`
```text
Resolving dependencies...
Got dependencies!
```

### `flutter analyze --fatal-infos`
```text
Analyzing job_hub...
No issues found! (ran in 6.1s)
```

### `flutter test --coverage`
```text
00:35 +216: All tests passed!

Coverage summary (coverage/lcov.info):
- Files covered: 76
- Lines hit (LH): 2774
- Lines found (LF): 4033
- Line coverage: 68.78%
```

### Backend & Firestore Rules Tests
```text
# cd functions && npm test
ℹ tests 71 | ℹ suites 12 | ℹ pass 71 | ℹ fail 0

# cd test/firestore_rules && npm test
ℹ tests 17 | ℹ suites 4 | ℹ pass 17 | ℹ fail 0
```

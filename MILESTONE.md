# JobHub — Final Submission Report

## 1. Final Project Status

### Done
- **Architecture & Navigation:** 18+ routes via `go_router`, Riverpod state management, `@freezed` immutable models, and feature-first folder structure under `lib/features/`.
- **Data Layer & Persistence:**
  - Local persistence via `shared_preferences` (`SettingsRepositoryImpl`, `JobLocalDataSource`) and `sqflite`.
  - Express REST API (`functions/src/`) behind repository interfaces (`AuthRepositoryImpl`, `JobSeekerProfileRepositoryImpl`, `JobRepositoryImpl`, `EmployerRepositoryImpl`, `ApplicationRepositoryImpl`, `MessageRemoteRepository`, `AiSummaryRepositoryImpl`).
  - Firebase Auth + Cloud Firestore (`SavedJobRepositoryImpl`, `NotificationRepositoryImpl`) with security rules (`firestore.rules`) and composite indexes (`firestore.indexes.json`).
- **Device & AI Features:**
  - `LocationService` and `NearbyJobsMapScreen` handle granted, denied, permanently denied, and disabled-service states with rationale and city-search fallback.
  - `AiSummaryRepositoryImpl` (`POST /jobs/:jobId/summary`) and resume review (`POST /applications/resume-review`) backed by Groq on the server with consent, visible disclosure, and deterministic fallback (`AI_FEATURE.md`).
- **Release, Branding & Accessibility:**
  - `development` (`com.smny.job_hub.dev`, `android/app/src/development/google-services.json`) and `production` (`com.smny.job_hub`, `android/app/src/production/google-services.json`) Android flavours, launcher icon, splash screen, `version: 1.0.0+1`, and `key.properties` release signing config (keystore & `key.properties` excluded from Git).
  - Signed production APK built (`app-production-release.apk`) pointing to the deployed Render Express API (`https://jobhub-api-tbr4.onrender.com`) with 90-second cold-start timeouts; Firestore rules & indexes deployed to `jobhub-smny`.
  - Automated 360 px / 900 px + 2.0x text-scale layout tests (`test/accessibility_layout_test.dart`), WCAG AA contrast tests (`test/core/theme_contrast_test.dart`), and `tooltip` labels on icon-only buttons.
  - Required docs and presentation created/updated: `README.md` (with `docs/screenshots/`), `AI_FEATURE.md`, `DECISIONS.md`, `PRIVACY.md` (with data-safety table), `USER_TEST.md`, `ACCESSIBILITY.md`, `RELEASE.md`, `AI_USAGE.md`, and `docs/JobHub_Presentation.pptx`.
- **Automated Testing & CI:**
  - GitHub Actions CI (`.github/workflows/ci.yml`) running `flutter pub get`, `flutter analyze --fatal-infos`, `flutter test --coverage`, and `cd functions && npm test` on Flutter `3.47.7` and Node `20`.
  - Failure-path tests for every active repository (`AuthRepositoryImpl`, `JobSeekerProfileRepositoryImpl`, `JobRepositoryImpl`, `EmployerRepositoryImpl`, `ApplicationRepositoryImpl`, `SavedJobRepositoryImpl`, `NotificationRepositoryImpl`, `SettingsRepositoryImpl`, `MessageRemoteRepository`, `AiSummaryRepositoryImpl`).
  - Main-story integration tests (`test/integration/main_stories_integration_test.dart`, `test/integration/applicants_profile_integration_test.dart`, `integration_test/app_flows_test.dart`) covering US1, US2, US3, US4, US5, US6, and US7.
  - Firestore security rules tests (`test/firestore_rules/firestore.rules.test.mjs`) covering allowed and denied operations.

### Final Verification Status
- **Fresh-clone verification on `fix/finalize-final-submission` (`Flutter 3.47.7`):** `flutter pub get`, `flutter analyze --fatal-infos` (0 issues), `flutter test --coverage` (**381/381 tests passed**, **76.69%** non-generated line coverage: `3967/5173`), and `cd functions && npm test` (**91 tests passed across 12 suites**) all passed.
- **Release & Submission:** Signed `app-production-release.apk` to be rebuilt for `production` flavour (`com.smny.job_hub`) pointing to `https://jobhub-api-tbr4.onrender.com` after peer-reviewed PR merge of `fix/finalize-final-submission` into `main` and `final` tag update.

---

## 2. Team Contributions & GitHub Review Record (Final Phase)

| Member | GitHub | PRs Authored | PRs Reviewed / Merged |
| --- | --- | --- | --- |
| Natnael Tigistu | `@NatnaelTigistu` | PR #27 (`test/natnael-repos-integration-ci`), PR #33 (`test/natnael-final-integration-milestone`), `fix/finalize-final-submission` (pending PR) | PR #29 (`feat/melkamu-device-accessibility`) |
| Samuel Asmare | `@SamuelAsmare` | PR #30 (`feat/resume-review-and-deadlines`), PR #32 (`feat/samuel-flavours-prod-release`), PR #37 (`fix/notification-badge-and-cv-download`) | PR #27 (`test/natnael-repos-integration-ci`), PR #28, PR #29, PR #33 |
| Melkamu Tsegaye | `@Melk77` | PR #29 (`feat/melkamu-device-accessibility`) | PR #28 (`feat/yadelew-ai-summary-feature`) |
| Yadelew Zemene | `@Yadelew-zemene` | PR #28 (`feat/yadelew-ai-summary-feature`) | PR #32 (`feat/samuel-flavours-prod-release`) |

---

## 3. Final Rubric Self-Score

| Rubric Area | Max Points | Self-Score (`level ÷ 4 × points`) | Evidence (1 Sentence) |
| --- | --- | --- | --- |
| Functionality | 20 | 4 ÷ 4 × 20 = **20.0 / 20** | All Must/Should user stories (`US1`–`US7`) and role-based workflows work end-to-end across 18+ `go_router` screens with loading, empty, error, and validation states. |
| Architecture and code quality | 15 | 4 ÷ 4 × 15 = **15.0 / 15** | Feature-first clean architecture with Riverpod, `@freezed` models, repository interfaces, zero active dead/sample fallbacks, and `flutter analyze --fatal-infos` passing with 0 issues. |
| Data and backend | 15 | 4 ÷ 4 × 15 = **15.0 / 15** | `shared_preferences`, `sqflite`, Express REST (`functions/` deployed on Render), Firebase Auth, Cloud Firestore (rules & indexes deployed), and Supabase Storage signed-URL CV uploads run behind repository interfaces. |
| Testing | 15 | 4 ÷ 4 × 15 = **15.0 / 15** | 381 Flutter tests (76.69% non-generated line coverage), 91 backend tests across 12 suites, 17 Firestore rules tests, loading/data/empty/error widget tests for all data-loading screens, and `US1`–`US7` integration tests all pass. |
| Device feature | 5 | 4 ÷ 4 × 5 = **5.0 / 5** | `geolocator` handles granted, denied, permanently denied, and disabled-service outcomes with rationale and city-search fallback. |
| AI feature | 5 | 4 ÷ 4 × 5 = **5.0 / 5** | Groq-backed job summary (loading authoritative Firestore jobs server-side) and resume review enforce explicit consent, visible AI disclosure, and bounded deterministic fallback. |
| User experience and accessibility | 10 | 4 ÷ 4 × 10 = **10.0 / 10** | Responsive layouts at 360 px and 900 px with 2.0x text scaling, WCAG AA contrast checks, and Flutter `meetsGuideline` tap-target/label/contrast tests pass in light and dark themes. |
| Documentation | 5 | 4 ÷ 4 × 5 = **5.0 / 5** | `README.md`, `AI_FEATURE.md`, `DECISIONS.md`, `PRIVACY.md`, `USER_TEST.md`, `ACCESSIBILITY.md`, `RELEASE.md`, `AI_USAGE.md` (with verified AI errors and individual declaration), `MILESTONE.md`, and the 8-slide `docs/JobHub_Presentation.pptx` are aligned and up to date. |
| Process | 5 | 3 ÷ 4 × 5 = **3.75 / 5** | All final-phase PRs (#27–#37 and `fix/finalize-final-submission`) use feature branches, peer review, and CI, with 1 point deducted for Milestone 2 PR #22 which a team member merged without peer review before branch-protection alignment. |
| Release | 5 | 4 ÷ 4 × 5 = **5.0 / 5** | Separate `development` and `production` Android flavours, branding, `version: 1.0.0+1`, keystore signing config, and signed `app-production-release.apk` are verified. |
| **Total** | **100** | **98.75 / 100** | All 10 rubric areas verified against the `fix/finalize-final-submission` codebase and test suite, with honest Process deduction for M2 PR #22. |

---

## 4. Verification Command Outputs (`Flutter 3.47.7`)

### `flutter pub get`
```text
Resolving dependencies...
Got dependencies!
```

### `flutter analyze --fatal-infos`
```text
Analyzing job_hub...
No issues found! (ran in 5.2s)
```

### `flutter test --coverage`
```text
00:43 +381: All tests passed!
Non-generated coverage: 3967/5173 (76.69%)
```

### Backend Tests (`cd functions && npm test`)
```text
ℹ tests 91 | ℹ suites 12 | ℹ pass 91 | ℹ fail 0
```

---

# JobHub — Milestone 2 Report
## Data, Backend and Tests
## 1. Project Overview and Milestone 2 Objectives

JobHub is a Flutter-based mobile job-search and recruitment platform designed to connect job seekers with employers. The application allows job seekers to discover vacancies, submit applications, save jobs, manage profiles, and communicate with employers. Employers can publish vacancies, manage applications, and review applicants.

Milestone 1 established the application's feature-first architecture, user interfaces, navigation, and sample-backed workflows.

Milestone 2 extends this foundation by introducing persistent data storage, backend integration, Firebase services, automated testing, and application documentation.

The main objective is to move the application from primarily in-memory and sample-backed workflows toward functional data-driven workflows.

### Milestone 2 Deliverables

The milestone consists of the following requirements:

1. **Local persistence:** Application data must remain available after stopping and restarting the application, using Drift or SharedPreferences as appropriate.
2. **REST web service:** At least one user story must use a working REST web service through a repository interface.
3. **Firebase integration:** At least one user story must use Firebase Authentication and Cloud Firestore through a repository interface.
4. **Authentication:** Applications with user accounts must implement authentication.
5. **Automated testing:** Repository implementations and main user flows must have automated tests.
6. **Documentation:** README.md must contain setup instructions that another developer or teaching assistant can follow.
7. **Release and accessibility preparation:** First-pass RELEASE.md, PRIVACY.md, and ACCESSIBILITY.md checklists must identify completed and outstanding items.

---

## 2. Milestone 2 Implementation Plan

The project follows the five parts specified in the course announcement.

### Part 1 — Planning and Data Source Allocation

The first part establishes which data source supports each user story, defines repository interfaces, and assigns ownership to team members.

#### 2.1 User Story and Data Source Mapping

| User Story | Feature | Data Source | Purpose |
|---|---|---|---|
| US1 — Register/login and manage a role-based profile | Authentication and Profile | Firebase | Authentication and cloud-backed user profiles. |
| US2 — Search, filter, and find nearby jobs | Job Discovery | REST API | Retrieve job listings and search results. |
| US3 — AI job-description summary | Job Details | REST API | Retrieve backend-generated job summaries, if included in the implemented scope. |
| US4 — Submit CV and apply | Applications | REST API / Local | Submit applications remotely and maintain relevant local application state. |
| US5 — Manage vacancies | Employer | REST API | Create, retrieve, update, and manage vacancies. |
| US6 — Review applicants and update status | Employer / Applications | REST API | Retrieve applicants and update application statuses. |
| US7 — Save jobs and track application updates | Saved Jobs / Notifications | Local / Firebase | Persist saved jobs and relevant user-specific data. |
| US8 — Real-time communication | Messaging | Firebase | Store and retrieve user conversations and messages, if implemented. |
| Application preferences | Settings | SharedPreferences | Persist theme and other lightweight preferences. |

The table represents the planned allocation of data sources. Actual implementation must be verified against the corresponding repository classes and working screens.

#### 2.2 Repository Interfaces

Each feature that manages data uses a repository interface to separate business logic from the underlying data source.

| Feature | Repository Interface | Example Methods |
|---|---|---|
| Authentication | `AuthRepository` | `signIn()`, `signUp()`, `signOut()`, `currentUser()` |
| User Profile | `UserRepository` | `getProfile()`, `updateProfile()` |
| Job Discovery | `JobRepository` | `getJobs()`, `getJobById()`, `searchJobs()` |
| Applications | `ApplicationRepository` | `applyForJob()`, `getApplications()`, `updateApplicationStatus()` |
| Saved Jobs | `SavedJobsRepository` | `getSavedJobs()`, `saveJob()`, `removeSavedJob()` |
| Employer Vacancies | `VacancyRepository` | `getVacancies()`, `createVacancy()`, `updateVacancy()`, `deleteVacancy()` |
| Messaging | `MessageRepository` | `getConversations()`, `getMessages()`, `sendMessage()` |
| Settings | `SettingsRepository` | `getThemeMode()`, `saveThemeMode()` |

The interfaces define the operations required by the application without exposing whether data is retrieved from local storage, a REST service, or Firebase.

#### 2.3 Team Ownership and Responsibilities

Each team member owns a data-related implementation area and participates in code review.

| Team Member | Primary Ownership | Responsibilities |
|---|---|---|
| Samuel Asmare | Firebase Authentication and integration | Authentication integration, session handling, repository coordination, and application-wide integration. |
| Melkamu Tsegaye | Local persistence | Drift/SharedPreferences implementation, local repository integration, and persistence verification. |
| Yadelew Zemene | REST API | REST client, data transfer objects, model mapping, API error handling, and backend communication. |
| Natnael Tigistu | Cloud Firestore and testing | Firestore repository implementation, cloud data operations, and testing coordination. |

**Collaboration requirement:** Each member authors and reviews Milestone 2 code. Ownership identifies the primary implementation responsibility and does not prevent other members from contributing or reviewing.

### Part 2 — Local Persistence

Local persistence ensures that application data is not lost when the application closes or restarts.

The team uses Drift or SharedPreferences according to the nature of the stored data.

#### 2.4 Persistence Strategy

| Data | Proposed Storage | Reason |
|---|---|---|
| Application preferences | SharedPreferences | Lightweight key-value data. |
| Theme mode | SharedPreferences | Simple user preference. |
| Saved jobs | Drift | Structured records and persistent retrieval. |
| Locally maintained application data | Drift | Structured and queryable data. |
| Other lightweight settings | SharedPreferences | Simple persistent configuration. |

#### 2.5 Repository Integration

Local storage implementations are placed behind repository interfaces.

The presentation layer communicates with repositories rather than accessing SharedPreferences or Drift directly.

The expected flow is:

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
Flutter Screen
      |
      v
Riverpod Provider
      |
      v
Repository Interface
      |
      v
Local Repository Implementation
      |
      v
SharedPreferences / Drift
```

#### 2.6 Persistence Verification

The team verifies persistence using the following procedure:

1. Launch the application.
2. Save or modify application data.
3. Close the application completely.
4. Restart the application.
5. Retrieve the previously saved data.
6. Confirm that the data is still available.

Persistence is considered complete only when the saved data survives an application restart.

### Part 3 — REST Web Service Integration

The third part introduces a REST data source for at least one user story.

The REST implementation must use the web service identified in the original project proposal.

#### 2.7 REST Integration Architecture

```text
Flutter Screen
      |
      v
Riverpod Provider
      |
      v
Repository Interface
      |
      v
REST Repository Implementation
      |
      v
API Client
      |
      v
REST Web Service
```

#### 2.8 REST Implementation Requirements

The REST integration includes:

- A reusable HTTP client.
- API request and response handling.
- Data Transfer Objects (DTOs).
- Mapping between DTOs and domain models.
- Repository implementation behind an interface.
- Error handling.
- Loading and error states in the relevant screens.

#### 2.9 DTO and Domain Model Mapping

DTOs represent the data structure received from or sent to the REST API.

Domain models represent the application's internal business data.

The mapping layer converts between these representations.

```text
REST API Response
       |
       v
      DTO
       |
       v
    Mapping
       |
       v
 Domain Model
       |
       v
 Repository
       |
       v
 Flutter UI
```

The UI should work with domain models rather than depending directly on API response structures.

#### 2.10 Error and Loading States

The relevant screens must handle:

- Loading: Data is being retrieved.
- Error: A request fails or the service is unavailable.
- Empty: The request succeeds but returns no records.
- Success: Data is retrieved and displayed.

At least one meaningful API error type must be communicated to the user through the relevant screen.

### Part 4 — Firebase Integration

The fourth part introduces Firebase Authentication and Cloud Firestore.

Firebase services must be accessed through repository interfaces.

#### 2.11 Firebase Authentication

Firebase Authentication manages user identity and authentication sessions.

Required workflows include:

- User registration.
- User login.
- User logout.
- Authentication state management.
- Session restoration.
- Access to authenticated application features.

The application initializes Firebase before rendering its main widget tree.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    const ProviderScope(
      child: JobHubApp(),
    ),
  );
}
```

The authentication repository provides an abstraction over Firebase Authentication.

#### 2.12 Cloud Firestore

Cloud Firestore provides cloud-based document storage.

It is used for at least one user story that requires Firebase-backed data.

Potential application data includes:

- User profile information.
- Saved jobs.
- User-specific application information.
- Conversations and messages.

The actual Firestore collections and operations must correspond to the implemented application features.

#### 2.13 Firebase Architecture

```text
Flutter Screen
      |
      v
Riverpod Provider
      |
      v
Repository Interface
      |
      v
Firebase Repository
      |
      +-------------------+
      |                   |
      v                   v
Firebase Auth        Cloud Firestore
      |                   |
      v                   v
User Identity       Cloud Documents
```

Authentication and Firestore access should be separated from presentation logic through their repository contracts.

The relevant screens must also represent loading, error, and empty states.

### Part 5 — Testing, Documentation and Checklists

Testing and documentation are maintained throughout implementation rather than postponed until the end.

#### 2.14 Data-Layer Testing

Each repository implementation requires tests using fake or mock dependencies.

| Component | Testing Objective |
|---|---|
| Local repositories | Verify saving, retrieving, updating, and deleting persistent data. |
| REST repositories | Verify successful responses, DTO mapping, and API error handling. |
| Authentication repositories | Verify registration, login, logout, and authentication state. |
| Firestore repositories | Verify document creation, retrieval, updating, and deletion. |

Tests should validate repository behavior without requiring unnecessary connections to production services.

#### 2.15 Main User Flow Testing

Automated tests should cover the main application workflows.

Examples include:

1. User registration and login.
2. Loading and displaying available jobs.
3. Searching for jobs.
4. Saving and retrieving saved jobs.
5. Submitting an application.
6. Employer vacancy management.
7. Retrieving user-specific information.
8. Handling failed requests and empty results.

The exact test scope should reflect the implemented features.

#### 2.16 Test Execution and Coverage

The team uses:

```bash
flutter test --coverage
```

The generated coverage report is used to summarize the tested application code.

The test summary and coverage information must be included in `MILESTONE.md`.

The report should contain actual test execution results, not previously recorded Milestone 1 results.

#### 2.17 README Documentation

The updated `README.md` must provide sufficient instructions for another developer or teaching assistant to set up and run JobHub.

Required documentation includes:

- Project overview.
- Prerequisites.
- Flutter and Dart requirements.
- Dependency installation.
- Firebase project configuration.
- REST API configuration.
- Environment configuration, where applicable.
- Application execution.
- Automated testing instructions.

#### 2.18 Release, Privacy and Accessibility Checklists

The team completes the first pass of the three course-provided checklist templates:

| File | Purpose |
|---|---|
| `RELEASE.md` | Initial assessment of release readiness. |
| `PRIVACY.md` | Initial assessment of privacy and data-handling requirements. |
| `ACCESSIBILITY.md` | Initial assessment of accessibility requirements. |

Each checklist identifies:

- Requirements that currently pass.
- Requirements that do not yet pass.
- Outstanding work.
- Relevant implementation notes.

These are first-pass checklists intended to receive feedback before final submission.

---

## 3. Milestone 2 Mini-Rubric

According to the official course announcement, Milestone 2 is assessed using a 10-point mini-rubric.

| Criterion | Maximum Points | Required Evidence |
|---|---:|---|
| Local persistence correct across restarts | 2 | Data remains available after stopping and restarting the application. |
| REST and Firebase sources each behind an interface; error and loading states handled | 2 | Both remote sources work through repository interfaces, with appropriate UI states. |
| Data-layer and flow tests passing | 2 | Repository tests and main user-flow tests pass. |
| README setup steps work on a TA's machine | 1 | Another developer can configure and run the project using the README. |
| Individual oral check | 3 | Each member demonstrates understanding through tracing, placing, and changing code. |
| **Total** | **10** | |


## 4. Git and Milestone Management

The team follows the instructor's milestone and tagging instructions.

### Milestone 1 Tag Protection

- The `m1` tag must not be moved, deleted, or pushed again.
- The tagged commit remains the version evaluated for Milestone 1.
- New work after the `m1` tag contributes to Milestone 2.

### Milestone 2 Development

- Development continues on the `main` branch as instructed.
- Team members use appropriate feature branches and pull requests to organize collaboration.
- Changes are reviewed and merged into the main branch.
- The final Milestone 2 version is tagged `m2`.

The tag should identify the actual completed and verified Milestone 2 commit.

---

## 5. Milestone 2 Verification Checklist

The following checklist summarizes the evidence required before considering the milestone complete.

| Requirement | Verification |
|---|---|
| User stories mapped to data sources | Documented in MILESTONE.md |
| Repository interfaces defined | Interfaces exist for relevant features |
| Team ownership assigned | Each member has an implementation and review responsibility |
| Local persistence implemented | Data survives application restarts |
| REST integration implemented | At least one user story uses the REST service |
| REST DTO and mapping implemented | DTO-to-domain mapping verified |
| Firebase Authentication implemented | Authentication workflows verified |
| Cloud Firestore implemented | At least one user story uses Firestore |
| Repository abstraction implemented | Both remote data sources are accessed through interfaces |
| Loading states implemented | Relevant screens handle loading |
| Error states implemented | Relevant screens communicate failures |
| Empty states implemented | Relevant screens handle empty results |
| Data-layer tests implemented | Fake/mock repository tests |
| Main user-flow tests implemented | Important workflows covered |
| Test coverage generated | `flutter test --coverage` |
| README updated | Setup instructions verified |
| RELEASE.md completed | First-pass checklist |
| PRIVACY.md completed | First-pass checklist |
| ACCESSIBILITY.md completed | First-pass checklist |
| MILESTONE.md updated | Implementation and test summary included |
| `m2` tag created | Final verified commit tagged |

---

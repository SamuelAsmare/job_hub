# JobHub — Milestone 2 Integration Contract

> **Tag Legend**
> - `[VERIFIED path:line]` — Directly observed in the repository at the cited file and line(s).
> - `[DECISION]` — Decided by the team's revised plan or course announcement.
> - `[PROPOSED]` — Suggested by this contract; requires team approval before implementation.
> - `[UNKNOWN]` — Cannot be determined from the repository or current decisions.

---

## 1. Purpose and Change Process

This document is the shared technical agreement between **Samuel Asmare**, **Melkamu Tsegaye**, **Yadelew Zemene**, and **Natnael Tigistu** `[VERIFIED project.yaml:17-33]` for **Milestone 2** of **JobHub** (Flutter + Riverpod frontend, Node.js/Express backend in `functions/`, Firebase Authentication, Cloud Firestore) `[DECISION]`. Its goal is to prevent conflicting schemas, routes, file edits, and Git history across parallel feature branches `[PROPOSED]`.

### How to Change This File
1. `[PROPOSED]` **Tell the group first** in the team chat/channel before opening a PR that modifies `docs/CONTRACT.md`.
2. `[PROPOSED]` Any change to an endpoint, Firestore collection/field, enum value, or shared file owner requires a PR reviewed according to the Git review rotation (Section 9) and explicit acknowledgement from any member whose owned feature is affected.
3. `[PROPOSED]` Do not silently diverge from this contract in code; update `docs/CONTRACT.md` in the same PR or a preceding PR.

---

## 2. Current Repository State (`[VERIFIED]` Only)

Repository audited at `HEAD -> main` (commit `9754f07`, tagged `m1`; `proposal` tag also exists, observed via `git log` / `git tag -l`).

### What Exists
- **Flutter app (`lib/`)**:
  - `pubspec.yaml` (`job_hub`, Dart SDK `>=3.3.0 <4.0.0`, `flutter_riverpod: ^3.5.0`, `freezed_annotation: ^3.1.0`, `go_router: ^18.1.4`, `geolocator: ^14.1.2`, `flutter_map: ^8.3.2`, `latlong2: ^0.10.1`, `file_picker: ^13.4.1`, `socket_io_client: ^3.1.6`) `[VERIFIED pubspec.yaml:1-21]`.
  - No Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`), HTTP client (`http`, `dio`), `json_serializable`, or `shared_preferences` packages are in `pubspec.yaml` `[VERIFIED pubspec.yaml:10-27]`.
  - `lib/main.dart`: initializes `WidgetsFlutterBinding.ensureInitialized()` and runs `ProviderScope(child: JobHubApp())` without Firebase initialization `[VERIFIED lib/main.dart:9-16]`.
  - `lib/core/constants/app_constants.dart`: defines `defaultSampleUserId = 'user_001'`, validation limits (`minPasswordLength = 6`, `maxCoverLetterLength = 1500`, `maxBioLength = 500`, `maxCvFileSizeMb = 5`, `allowedCvExtensions = ['pdf', 'doc', 'docx']`), pagination/timeout constants (`defaultPageSize = 20`, `networkTimeoutSeconds = 30`), and SharedPreferences keys `[VERIFIED lib/core/constants/app_constants.dart:13-40]`.
  - `lib/core/providers/app_providers.dart`: defines `AppSessionState`, `AppSessionNotifier`, `appSessionProvider`, `currentUserIdProvider`, `currentUserRoleProvider`, `AppThemeModeNotifier`, `appThemeModeProvider`, and a core `UserRole` enum (`guest`, `jobSeeker`, `employer`) `[VERIFIED lib/core/providers/app_providers.dart:7-137]`.
  - `lib/core/router/route_names.dart` and `lib/core/router/app_router.dart`: GoRouter routes and role-based redirect guards `[VERIFIED lib/core/router/route_names.dart:1-87]`, `[VERIFIED lib/core/router/app_router.dart:61-126]`.
  - Nine feature modules under `lib/features/`: `applications`, `authentication`, `employer`, `jobs`, `messaging`, `notifications`, `profile`, `saved_jobs`, `settings` `[VERIFIED MILESTONE.md:12]`.
  - Ten Freezed domain models under `lib/features/*/domain/models/` (none have `fromJson`/`toJson` factories):
    - `User` `[VERIFIED lib/features/authentication/domain/models/user.dart:10-18]`
    - `JobSeekerProfile` `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:5-15]`
    - `EmployerProfile` `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:6-17]`
    - `Job` `[VERIFIED lib/features/jobs/domain/models/job.dart:5-22]`
    - `Application` (+ `ApplicationAiReview`) `[VERIFIED lib/features/applications/domain/models/application.dart:13-39]`
    - `SavedJob` `[VERIFIED lib/features/saved_jobs/domain/models/saved_job.dart:5-12]`
    - `Notification` (`AppNotification`) `[VERIFIED lib/features/notifications/domain/models/notification.dart:5-19]`
    - `Conversation` `[VERIFIED lib/features/messaging/domain/models/conversation.dart:5-18]`
    - `Message` `[VERIFIED lib/features/messaging/domain/models/message.dart:11-23]`
    - `AppSettings` `[VERIFIED lib/features/settings/domain/models/app_settings.dart:5-13]`
  - Repository interfaces under `lib/features/*/domain/repositories/` backed by in-memory/local data sources `[VERIFIED MILESTONE.md:18]`.
- **Documentation & Config**:
  - `README.md` `[VERIFIED README.md:1-2]`, `project.yaml` `[VERIFIED project.yaml:1-33]`, `PROPOSAL.md` `[VERIFIED PROPOSAL.md:1-208]`, `MILESTONE.md` `[VERIFIED MILESTONE.md:1-149]`, `.gitignore` `[VERIFIED .gitignore:1-27]`.

### What Does Not Exist
- `functions/` — **does not exist**.
- `firebase.json` — **does not exist**.
- `firestore.rules` — **does not exist**.
- `docs/` (prior to creating `docs/CONTRACT.md`) — **does not exist**.
- `.env` or `.env.example` — **does not exist**.

---

## 3. Firestore Collections

### Architecture Split (`[DECISION]`)
- **Direct Flutter -> Cloud Firestore**: `savedJobs` and `notifications` `[DECISION]`.
- **Express REST API (`functions/`) -> Cloud Firestore**: `jobs`, `applications`, `employer` (vacancies & employer profiles), and `profile` / `users` `[DECISION]`.
- **Messaging (`conversations`, `messages`) and `settings`**: Whether messaging data persists locally in Milestone 2 is `[UNKNOWN]` (not decided). `PROPOSAL.md` lists `shared_preferences` for small UI/theme preferences `[VERIFIED PROPOSAL.md:126-128]` and Cloud storage for conversations/messages `[VERIFIED PROPOSAL.md:137]`, while Milestone 1 uses local/in-memory datasources `[VERIFIED MILESTONE.md:18]`.

### Security Model (`[DECISION]` / `[PROPOSED]`)
- **Backend (Express in `functions/`)**: Uses the Firebase Admin SDK, which **bypasses `firestore.rules`** `[PROPOSED]`. Therefore, Express middleware and route handlers MUST verify the Firebase ID token, check the caller's `role`, and enforce resource ownership (`uid == employerId` or `uid == applicantId` / `uid == userId`) in code `[PROPOSED]`.
- **Direct Flutter Access (`savedJobs`, `notifications`)**: Protected **only by `firestore.rules`** `[PROPOSED]`. Rules MUST require `request.auth != null` and restrict reads/writes to documents owned by `request.auth.uid` `[PROPOSED]`.
- **No-card Firebase rule**: Use only Firebase services that require no payment card `[DECISION]` (e.g., Firebase Auth + Cloud Firestore; avoid Firebase Storage if Blaze plan/card is required—see Section 10.1 #3 for CV reference options).

### Collection Specifications

#### 3.1 `users` (`[PROPOSED]`)
- **Document ID**: `{uid}` (Firebase Auth UID) `[PROPOSED]`.
- **Access**: Via Express REST API (`Auth` / `Profile`) `[DECISION]`; `firestore.rules` denies direct client writes `[PROPOSED]`.
- **Who writes**: Backend on registration (only if `users/{uid}` does not yet exist; `role` is immutable after creation) or profile update (`uid == request.auth.uid`) `[PROPOSED]`.
- **Who reads**: Backend for authenticated owner (`uid == request.auth.uid`) or public author/company display fields as needed `[PROPOSED]`.
- **Fields** (`[PROPOSED]` vs `User` in `lib/features/authentication/domain/models/user.dart:12-18`):
  - `id`: `string` (`== uid`) — `[VERIFIED lib/features/authentication/domain/models/user.dart:13]`
  - `fullName`: `string` — `[VERIFIED lib/features/authentication/domain/models/user.dart:14]` (Note: `PROPOSAL.md:95` calls this `name` `[VERIFIED PROPOSAL.md:95]`)
  - `email`: `string` — `[VERIFIED lib/features/authentication/domain/models/user.dart:15]`
  - `role`: `string` (`"jobSeeker"` | `"employer"`) — `[VERIFIED lib/features/authentication/domain/models/user.dart:5-8,16]`
  - `profileImage`: `string | null` — `[VERIFIED lib/features/authentication/domain/models/user.dart:17]`
  - `createdAt`: `Timestamp` — `[PROPOSED]` (extra field not in Dart `User`)
  - `updatedAt`: `Timestamp` — `[PROPOSED]` (extra field not in Dart `User`)

#### 3.2 `jobSeekerProfiles` (`[PROPOSED]`)
- **Document ID**: `{uid}` (Firebase Auth UID, 1:1 with job seeker user) `[PROPOSED]`.
- **Access**: Via Express REST API (`Profile`) `[DECISION]`.
- **Who writes**: Backend when `request.auth.uid == uid` and user role is `jobSeeker` `[PROPOSED]`.
- **Who reads**: Backend for owner (`uid`) and for employers who have an application from `uid` for one of their jobs (via `GET /profile/seeker/:userId`) `[PROPOSED]`.
- **Fields** (`JobSeekerProfile` in `lib/features/profile/domain/models/job_seeker_profile.dart:7-15`):
  - `userId`: `string` (`== uid`) — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:8]`
  - `phone`: `string | null` — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:9]`
  - `bio`: `string | null` — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:10]`
  - `skills`: `array<string>` (default `[]`) — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:11]`
  - `education`: `array<string>` (default `[]`) — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:12]`
  - `experience`: `array<string>` (default `[]`) — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:13]`
  - `cvUrl`: `string | null` — `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:14]`
  - `updatedAt`: `Timestamp` — `[PROPOSED]` (extra field not in Dart `JobSeekerProfile`)

#### 3.3 `employerProfiles` (`[PROPOSED]`)
- **Document ID**: `{uid}` (Firebase Auth UID, 1:1 with employer user) `[PROPOSED]`.
- **Access**: Via Express REST API (`Employer`) `[DECISION]`.
- **Who writes**: Backend when `request.auth.uid == employerId` and user role is `employer` `[PROPOSED]`.
- **Who reads**: Backend (public/authenticated job seekers viewing company info, and owner) `[PROPOSED]`.
- **Canonical company rule (`[PROPOSED]`)**: `employerProfiles/{uid}` is the canonical source of `companyName` and `logoUrl`. When creating a vacancy (`POST /employer/vacancies`), the backend populates `companyName` and `companyLogo` from `employerProfiles/{uid}` (falling back to the request body if no profile exists). When an employer updates their profile (`PUT /employer/profile`), the backend batch-updates `companyName` and `companyLogo` on all existing `jobs` where `employerId == uid`.
- **Fields** (`EmployerProfile` in `lib/features/employer/domain/models/employer_profile.dart:8-17`):
  - `employerId`: `string` (`== uid`) — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:9]`
  - `companyName`: `string` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:10]`
  - `industry`: `string` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:11]`
  - `description`: `string` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:12]`
  - `location`: `string | null` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:13]`
  - `website`: `string | null` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:14]`
  - `phone`: `string | null` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:15]`
  - `logoUrl`: `string | null` — `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:16]`
  - `updatedAt`: `Timestamp` — `[PROPOSED]` (extra field not in Dart `EmployerProfile`)

#### 3.4 `jobs` (`[PROPOSED]`)
- **Single-collection rule**: A vacancy in the Employer module (`Job` model used in `EmployerRepository` `[VERIFIED lib/features/employer/domain/repositories/employer_repository.dart:11-24]`) and a job in the Jobs module (`Job` model used in `JobRepository` `[VERIFIED lib/features/jobs/domain/repositories/job_repository.dart:4-23]`) MUST be stored in **one `jobs` collection** `[PROPOSED]`. (In Milestone 1, `JobLocalDataSource` and `EmployerLocalDataSource` hold separate in-memory lists `[VERIFIED lib/features/jobs/data/datasources/job_local_datasource.dart:5]`, `[VERIFIED lib/features/employer/data/datasources/employer_local_datasource.dart:7]`.)
- **Document ID**: Auto-generated Firestore ID (`jobId`) `[PROPOSED]`.
- **Access**: Via Express REST API (`Jobs` / `Employer`) `[DECISION]`.
- **Who writes**: Backend only, by authenticated `employer` owning `employerId == uid` `[PROPOSED]`.
- **Who reads**: Backend (public / guest-browsable `[VERIFIED lib/core/router/app_router.dart:72-73]`, plus employer's own vacancies) `[PROPOSED]`.
- **Fields** (`Job` in `lib/features/jobs/domain/models/job.dart:7-22`):
  - `id`: `string` (`== doc.id`) — `[VERIFIED lib/features/jobs/domain/models/job.dart:8]`
  - `title`: `string` — `[VERIFIED lib/features/jobs/domain/models/job.dart:9]`
  - `companyName`: `string` — `[VERIFIED lib/features/jobs/domain/models/job.dart:10]`
  - `companyLogo`: `string | null` — `[VERIFIED lib/features/jobs/domain/models/job.dart:11]`
  - `location`: `string` — `[VERIFIED lib/features/jobs/domain/models/job.dart:12]`
  - `description`: `string` — `[VERIFIED lib/features/jobs/domain/models/job.dart:13]`
  - `requirements`: `array<string>` — `[VERIFIED lib/features/jobs/domain/models/job.dart:14]`
  - `employmentType`: `string` — `[VERIFIED lib/features/jobs/domain/models/job.dart:15]`
  - `salary`: `string | null` — `[VERIFIED lib/features/jobs/domain/models/job.dart:16]`
  - `postedAt`: `Timestamp` (REST: ISO 8601 string) — `[VERIFIED lib/features/jobs/domain/models/job.dart:17]`
  - `deadline`: `Timestamp | null` (REST: ISO 8601 string | null) — `[VERIFIED lib/features/jobs/domain/models/job.dart:18]`
  - `employerId`: `string` — `[VERIFIED lib/features/jobs/domain/models/job.dart:19]`
  - `latitude`: `number | null` — `[VERIFIED lib/features/jobs/domain/models/job.dart:20]`
  - `longitude`: `number | null` — `[VERIFIED lib/features/jobs/domain/models/job.dart:21]`
  - `status`: `string` (`"open"` | `"closed"`, default `"open"` on `POST /employer/vacancies`) — `[PROPOSED]` (present in `PROPOSAL.md:101`, missing from Dart `Job`)
  - `updatedAt`: `Timestamp` — `[PROPOSED]` (extra field not in Dart `Job`)

#### 3.5 `applications` (`[PROPOSED]`)
- **Document ID**: `{jobId}_{applicantId}` to enforce one application per job per seeker `[PROPOSED]`.
- **Access**: Via Express REST API (`Applications`) `[DECISION]`.
- **Who writes**: Backend creates when `role == jobSeeker` (`applicantId == uid`); backend updates `status` / `employerFeedback` when `role == employer` and `employerId == uid` `[PROPOSED]`.
- **Who reads**: Backend for `applicantId == uid` (job seeker's applications) or `employerId == uid` (employer's applicants for a vacancy) `[PROPOSED]`.
- **Fields** (`Application` in `lib/features/applications/domain/models/application.dart:26-39`):
  - `id`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:27]`
  - `jobId`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:28]`
  - `jobTitle`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:29]`
  - `companyName`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:30]`
  - `applicantId`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:31]`
  - `employerId`: `string` (copied server-side from `jobs/{jobId}.employerId` on creation so employers can query/authorize without extra joins) — `[PROPOSED]` (missing from Dart `Application`)
  - `cvReference`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:32]`
  - `cvFileName`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:33]`
  - `coverLetter`: `string` — `[VERIFIED lib/features/applications/domain/models/application.dart:34]`
  - `appliedAt`: `Timestamp` (REST: ISO 8601 string) — `[VERIFIED lib/features/applications/domain/models/application.dart:35]`
  - `status`: `string` (`ApplicationStatus`: `"pending"` | `"reviewed"` | `"shortlisted"` | `"accepted"` | `"rejected"`) — `[VERIFIED lib/features/applications/domain/models/application.dart:5-11,36]`
  - `aiReview`: `map | null` (`strengths`, `weaknesses`, `missingInformation`, `grammarSuggestions`, `improvementRecommendations`, all `array<string>`) — `[VERIFIED lib/features/applications/domain/models/application.dart:14-21,37]`
  - `employerFeedback`: `string | null` — `[VERIFIED lib/features/applications/domain/models/application.dart:38]`
  - `updatedAt`: `Timestamp` — `[PROPOSED]` (extra field not in Dart `Application`)

#### 3.6 `savedJobs` (`[PROPOSED]`)
- **Document ID**: `{uid}_{jobId}` to prevent duplicate saves `[PROPOSED]`.
- **Access**: **Direct Flutter -> Cloud Firestore** `[DECISION]`.
- **Who writes**: Authenticated user via `firestore.rules` `[PROPOSED]`:
  - `create`: `request.auth != null && request.resource.data.userId == request.auth.uid && docId == request.auth.uid + '_' + request.resource.data.jobId`
  - `delete`: `request.auth != null && resource.data.userId == request.auth.uid`
  - `update`: denied (saves are created or deleted)
- **Who reads**: Authenticated owner (`request.auth.uid == resource.data.userId`) via `firestore.rules` `[PROPOSED]`.
- **Fields** (`SavedJob` in `lib/features/saved_jobs/domain/models/saved_job.dart:6-12`):
  - `id`: `string` (`== "{uid}_{jobId}"`) — `[VERIFIED lib/features/saved_jobs/domain/models/saved_job.dart:8]`
  - `userId`: `string` — `[VERIFIED lib/features/saved_jobs/domain/models/saved_job.dart:9]`
  - `jobId`: `string` — `[VERIFIED lib/features/saved_jobs/domain/models/saved_job.dart:10]`
  - `savedAt`: `Timestamp` — `[VERIFIED lib/features/saved_jobs/domain/models/saved_job.dart:11]`

#### 3.7 `notifications` (`[PROPOSED]`)
- **Document ID**: Auto-generated Firestore ID (`notificationId`) `[PROPOSED]`.
- **Access**: **Direct Flutter -> Cloud Firestore** for reading and marking `isRead` `[DECISION]`; backend (Admin SDK) creates notifications when application status changes `[PROPOSED]`.
- **Who writes**: Backend creates; authenticated owner (`request.auth.uid == resource.data.userId`) may update **only** `isRead` (to `true`, checking `request.resource.data.diff(resource.data).affectedKeys().hasOnly(['isRead'])`) via `firestore.rules` `[PROPOSED]`.
- **Who reads**: Authenticated owner (`request.auth.uid == resource.data.userId`) via `firestore.rules` `[PROPOSED]`.
- **Fields** (`Notification` in `lib/features/notifications/domain/models/notification.dart:6-15`):
  - `id`: `string` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:7]`
  - `userId`: `string` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:9]`
  - `title`: `string` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:10]`
  - `message`: `string` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:11]`
  - `type`: `string` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:12]`
  - `isRead`: `bool` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:13]`
  - `createdAt`: `Timestamp` — `[VERIFIED lib/features/notifications/domain/models/notification.dart:14]`

#### 3.8 Firestore Composite Indexes (`[PROPOSED]`)
Natnael maintains `firestore.indexes.json` `[PROPOSED]` in coordination with all feature owners. Plan and verify these compound indexes against actual queries:

| Collection | Fields (in order) | Used By |
| --- | --- | --- |
| `jobs` | `status` ASC, `postedAt` DESC | `GET /jobs` (open jobs) |
| `jobs` | `status` ASC, `employmentType` ASC, `postedAt` DESC | `GET /jobs?employmentType=...` |
| `jobs` | `employerId` ASC, `postedAt` DESC | `GET /employer/vacancies` |
| `applications` | `applicantId` ASC, `appliedAt` DESC | `GET /applications/me` |
| `applications` | `jobId` ASC, `appliedAt` DESC | `GET /applications/job/:jobId` |
| `applications` | `employerId` ASC, `appliedAt` DESC | Employer-scoped applicant queries |
| `applications` | `jobId` ASC, `status` ASC, `appliedAt` DESC | Filtering job applicants by status |
| `savedJobs` | `userId` ASC, `savedAt` DESC | Direct Flutter `SavedJobRepository` |
| `notifications` | `userId` ASC, `createdAt` DESC | Direct Flutter `NotificationRepository` |

---

## 4. Shared Enumerations and Dart Mismatches

| Enum / Field | Dart Definition (`[VERIFIED]`) | Values in Dart | Proposed Wire / Firestore Values (`[PROPOSED]`) | Mismatch / Notes |
| --- | --- | --- | --- | --- |
| `UserRole` (Auth model) | `lib/features/authentication/domain/models/user.dart:5-8` | `jobSeeker`, `employer` | `"jobSeeker"`, `"employer"` | Two separate `UserRole` enums exist in Dart! |
| `UserRole` (Core session) | `lib/core/providers/app_providers.dart:7-11` | `guest`, `jobSeeker`, `employer` | Client-only `guest`; `"jobSeeker"`, `"employer"` on wire | `app_router.dart:194-196` bridges them by string `.name == 'employer'` `[VERIFIED lib/core/router/app_router.dart:194-196]`. |
| `ApplicationStatus` | `lib/features/applications/domain/models/application.dart:5-11` | `pending`, `reviewed`, `shortlisted`, `accepted`, `rejected` | `"pending"`, `"reviewed"`, `"shortlisted"`, `"accepted"`, `"rejected"` | Exact match if camelCase/lowercase preserved. |
| `MessageType` | `lib/features/messaging/domain/models/message.dart:5-9` | `text`, `image`, `file` | `"text"`, `"image"`, `"file"` (if persisted) | Messaging persistence in M2 is `[UNKNOWN]`. |
| `SocketConnectionState` | `lib/features/messaging/data/datasources/message_socket_service.dart:5-10` | `connecting`, `connected`, `disconnected`, `error` | N/A (client-only) | Not persisted. |
| `Notification.type` | `lib/features/notifications/domain/models/notification.dart:12` | `String`; badge handles `'application_status'`, `'message'`, `'job_alert'` `[VERIFIED lib/features/notifications/presentation/widgets/notification_type_badge.dart:47-68]`, sample data also uses `'system'` `[VERIFIED lib/features/notifications/data/sample_data/sample_notifications.dart:47]` (falls through to `default:` `[VERIFIED lib/features/notifications/presentation/widgets/notification_type_badge.dart:69-75]`) | `"application_status"`, `"message"`, `"job_alert"`, `"system"` | Dart uses `String`, not an `enum`; UI switches on snake_case strings. |
| `Job.employmentType` | `lib/features/jobs/domain/models/job.dart:15` | `String` (UI dropdown: `'Full-time'`, `'Part-time'`, `'Contract'`, `'Internship'`, `'Remote'` `[VERIFIED lib/features/employer/presentation/screens/post_vacancy_screen.dart:198-202]`) | `"Full-time"`, `"Part-time"`, `"Contract"`, `"Internship"`, `"Remote"` | Dart uses `String`, not an `enum`; UI uses Title-Case with hyphen. |
| `AppSettings.themeMode` | `lib/features/settings/domain/models/app_settings.dart:12` | `String` (`'light'`, `'dark'`, `'system'` `[VERIFIED lib/core/providers/app_providers.dart:123-130]`) | `"light"`, `"dark"`, `"system"` | Stored locally via `shared_preferences` in M1/Proposal `[VERIFIED PROPOSAL.md:126-128]`. |

---

## 5. Naming and Format Conventions (`[PROPOSED]`)

- **JSON & Firestore field names**: `camelCase` matching the Freezed Dart field names (e.g., `fullName`, `companyName`, `employerId`, `postedAt`, `appliedAt`, `cvReference`).
- **Firestore collection names**: plural `camelCase` (`users`, `jobSeekerProfiles`, `employerProfiles`, `jobs`, `applications`, `savedJobs`, `notifications`).
- **Dates**:
  - **In Firestore**: native Firestore `Timestamp`.
  - **In REST API JSON (request & response)**: ISO 8601 UTC strings (e.g., `"2026-12-20T12:00:00.000Z"`), parsed with `DateTime.parse(...)` in Dart.
- **IDs**: String UUIDs / Firestore document IDs; `savedJobs` uses composite `{uid}_{jobId}`; `applications` uses composite `{jobId}_{applicantId}`.
- **Dart serialization**: None of the 10 Freezed models currently have `fromJson`/`toJson` (`json_serializable` is not in `pubspec.yaml` `[VERIFIED pubspec.yaml:10-27]`). Either add `json_serializable` + `fromJson` or write explicit DTO/mapper functions in `data/` `[PROPOSED]`.

---

## 6. REST Contract

### 6.1 Base URL & Environments
- **Local Emulator URL**: `[PROPOSED]` `http://10.0.2.2:5001/<project-id>/<region>/api` (Android emulator) or `http://localhost:5001/<project-id>/<region>/api` (host/iOS), configurable via `--dart-define=API_BASE_URL=...` `[PROPOSED]`. Whether the Firebase Emulator Suite is used is `[UNKNOWN]`.
- **Deployed Cloud Functions URL**: `[UNKNOWN]` (not deployed; whether deployed Cloud Functions require a paid plan is `[UNKNOWN]`).

### 6.2 Authentication Header (`[PROPOSED]`)
All protected endpoints require:
`Authorization: Bearer <Firebase ID token>`
Express middleware verifies the token with `admin.auth().verifyIdToken(token)` and attaches `req.user = { uid, email, role }` (loading `role` from `users/{uid}`) `[PROPOSED]`.

### 6.3 Standard Response Envelopes (`[PROPOSED]`)
- **Success**: `{ "success": true, "data": {}, "meta": { "page": 1, "limit": 20, "total": 42 } }` (`meta` omitted on non-paginated responses.)
- **Error**: `{ "success": false, "error": { "code": "VALIDATION_ERROR", "message": "Human-readable description", "details": {} } }`

### 6.4 HTTP Status to Flutter Typed Error Mapping (`[PROPOSED]`)

| Condition / HTTP Status | Error `code` (`[PROPOSED]`) | Flutter Typed Error |
| --- | --- | --- |
| Socket/timeout/DNS failure (no HTTP response) | `NETWORK_ERROR` | `network` |
| `401 Unauthorized` (missing/expired/invalid token) | `UNAUTHORIZED` | `unauthorized` |
| `403 Forbidden` (wrong role or not resource owner) | `FORBIDDEN` | `forbidden` |
| `404 Not Found` | `NOT_FOUND` | `notFound` |
| `400 Bad Request` / `409 Conflict` / `422 Unprocessable Entity` | `VALIDATION_ERROR` / `CONFLICT` | `validation` |
| `500 Internal Server Error` / `502` / `503` | `INTERNAL_ERROR` | `server` |
| Any other unexpected status/parse error | `UNKNOWN_ERROR` | `unknown` |

### 6.5 Route Table
All routes below are **`[NOT BUILT]`** (`functions/` does not exist). Feature ownership follows `[DECISION]` assignments; exact route paths, query/body schemas, and router prefixes are `[PROPOSED]`.

| Method | Path (`[PROPOSED]`) | Owner (`[DECISION]`) | Auth | Role | Request Body / Query (`[PROPOSED]`) | Response `data` (`[PROPOSED]`) | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `GET` | `/health` | Samuel | No | Public | — | `{ status: "ok" }` | `NOT BUILT` |
| `POST` | `/auth/register` | Yadelew | Yes (Bearer) | Any (first-time only; `409 CONFLICT` if `users/{uid}` exists) | `{ fullName, role, companyName?, industry?, description? }` | `User` | `NOT BUILT` |
| `GET` | `/auth/me` | Yadelew | Yes | Any | — | `User` | `NOT BUILT` |
| `GET` | `/profile/seeker` | Yadelew | Yes | `jobSeeker` | — | `JobSeekerProfile` | `NOT BUILT` |
| `GET` | `/profile/seeker/:userId` | Yadelew | Yes | `jobSeeker` (self) or `employer` (with an application from `:userId`) | — | `{ user: User, profile: JobSeekerProfile }` | `NOT BUILT` |
| `PUT` | `/profile/seeker` | Yadelew | Yes | `jobSeeker` | `{ phone?, bio?, skills?, education?, experience?, cvUrl? }` | `JobSeekerProfile` | `NOT BUILT` |
| `GET` | `/jobs` | Melkamu | No | Public | Query: `?q=&location=&employmentType=&lat=&lng=&radiusKm=&page=&limit=` | `Job[]` | `NOT BUILT` |
| `GET` | `/jobs/:jobId` | Melkamu | No | Public | — | `Job` | `NOT BUILT` |
| `GET` | `/employer/profile` | Natnael | Yes | `employer` | — | `EmployerProfile` | `NOT BUILT` |
| `PUT` | `/employer/profile` | Natnael | Yes | `employer` | `{ companyName, industry, description, location?, website?, phone?, logoUrl? }` | `EmployerProfile` | `NOT BUILT` |
| `GET` | `/employer/vacancies` | Natnael | Yes | `employer` | — | `Job[]` (where `employerId == uid`) | `NOT BUILT` |
| `GET` | `/employer/vacancies/:jobId` | Natnael | Yes | `employer` (owner) | — | `Job` | `NOT BUILT` |
| `POST` | `/employer/vacancies` | Natnael | Yes | `employer` | `{ title, companyName, companyLogo?, location, description, requirements, employmentType, salary?, deadline?, latitude?, longitude? }` (server sets `status = "open"`) | `Job` | `NOT BUILT` |
| `PUT` | `/employer/vacancies/:jobId` | Natnael | Yes | `employer` (owner) | Partial/full `Job` fields (incl. `status`) | `Job` | `NOT BUILT` |
| `DELETE` | `/employer/vacancies/:jobId` | Natnael | Yes | `employer` (owner) | — | `{ deleted: true, id }` | `NOT BUILT` |
| `GET` | `/applications/me` | Samuel | Yes | `jobSeeker` | — | `Application[]` | `NOT BUILT` |
| `POST` | `/applications` | Samuel | Yes | `jobSeeker` | `{ jobId, cvReference, cvFileName, coverLetter }` | `Application` | `NOT BUILT` |
| `GET` | `/applications/:applicationId` | Samuel | Yes | `jobSeeker` (owner) or `employer` (job owner) | — | `Application` | `NOT BUILT` |
| `GET` | `/applications/job/:jobId` | Samuel | Yes | `employer` (job owner) | — | `Application[]` | `NOT BUILT` |
| `PATCH` | `/applications/:applicationId/status` | Samuel | Yes | `employer` (job owner) | `{ status, employerFeedback? }` | `Application` | `NOT BUILT` |

**Query & Router Notes (`[PROPOSED]`)**:
- **`GET /jobs` Firestore query strategy**: Cloud Firestore does not natively support case-insensitive substring search (`q`, `location`) or geo-radius queries (`lat`, `lng`, `radiusKm`) with offset pagination (`page`, `limit`). In Milestone 2, `GET /jobs` queries Firestore for `status == "open"` (plus `employmentType` if provided), then applies case-insensitive substring filtering, Haversine distance filtering, and `page`/`limit` slicing in Express memory.
- **Router prefix separation**: Each owner mounts their own router in `functions/src/app.js` (`/auth`, `/profile`, `/jobs`, `/employer`, `/applications`) so no two owners edit the same router file.

---

## 7. Shared Files and Their Editors

| File | Current State | Primary Owner / Editor | Rule (`[PROPOSED]`) |
| --- | --- | --- | --- |
| `pubspec.yaml` | `[VERIFIED pubspec.yaml:1-33]` | Samuel `[DECISION]` (`core/`) | Coordinate before adding/upgrading packages; run `flutter pub get` and commit `pubspec.lock`. |
| `lib/main.dart` | `[VERIFIED lib/main.dart:1-39]` | Samuel `[DECISION]` (`main.dart`) | Coordinate Firebase init changes with Yadelew (Auth) and Natnael (Firebase setup). |
| `lib/core/router/app_router.dart` & `route_names.dart` | `[VERIFIED lib/core/router/app_router.dart:1-433]` | Samuel `[DECISION]` (`core/`) | Do not rename existing routes without updating all callers. |
| `lib/core/providers/app_providers.dart` | `[VERIFIED lib/core/providers/app_providers.dart:1-137]` | Samuel `[DECISION]` (`core/`) | `appSessionProvider` updates from Firebase Auth coordinated between Samuel and Yadelew. |
| `functions/src/app.js` | Does not exist | Samuel `[DECISION]` (Express foundation) | Mounts feature routers (`/auth`, `/profile`, `/jobs`, `/employer`, `/applications`). |
| `functions/package.json` | Does not exist | Samuel `[DECISION]` (Express foundation) | Coordinate dependency additions across backend owners. |
| `functions/src/middleware/*` | Does not exist | Samuel `[DECISION]` (auth & error middleware) | All protected routes must use shared auth & error middleware. |
| `firestore.rules` | Does not exist | Natnael `[DECISION]` | Must enforce `request.auth != null` and `uid` ownership for `savedJobs` and `notifications`. |
| `firebase.json` | Does not exist | Natnael `[DECISION]` (Firebase project setup) | Defines `functions` and `firestore` config; emulator ports if used. |

---

## 8. Environment and Setup

### What a TA Needs (`[PROPOSED]` / `[UNKNOWN]`)
- Flutter SDK (Dart `>=3.3.0 <4.0.0` `[VERIFIED pubspec.yaml:8]`) and Node.js (version `[UNKNOWN]` until `functions/package.json` is created).
- Firebase project configuration and either Firebase Emulator Suite or deployed backend URL (`[UNKNOWN]`).
- Sample/test accounts or seed script (`[PROPOSED]`).

### Files Committed as `.example` (`[PROPOSED]`)
- `functions/.env.example` (placeholder keys, no real secrets).
- `.env.example` at repo root if Flutter uses `.env` (currently `.env` and `.env.*` are ignored `[VERIFIED .gitignore:2-3]`).

### What Must Never Be Committed
- `[DECISION]` **Do not commit credentials** (course rule).
- `[VERIFIED .gitignore:1-27]` Currently ignores: `.env`, `.env.*`, `.dart_tool/`, `build/`, `android/local.properties`, `android/key.properties`, `*.log`, `.DS_Store`, `Thumbs.db`.
- `[PROPOSED]` Never commit Firebase Admin service account JSON keys (`*serviceAccount*.json`, `firebase-adminsdk-*.json`) or real API keys (e.g., xAI Grok key `[VERIFIED PROPOSAL.md:157]`). Add service account patterns to `.gitignore` when `functions/` is created.

---

## 9. Git Rules (`[DECISION]` unless marked `[PROPOSED]`)

- **Review rotation**: `Samuel -> Melkamu -> Yadelew -> Natnael -> Samuel` `[DECISION]`.
- **Merge strategy**: **Merge commits only**; **nobody merges their own PR** `[DECISION]`.
- **Tag protection**: **Do not move the `m1` tag** `[DECISION]` (`m1` exists at `9754f07`, observed via `git tag -l`).
- **Branch naming** (`[PROPOSED]`): `feat/<owner>-<short-topic>` or `fix/<owner>-<short-topic>`, branched from `main`.
- **Never commit** `.env`, service account keys, or build artifacts `[DECISION]` / `[VERIFIED .gitignore:1-27]`.

---

## 10. Open Questions and Dart-vs-Contract Mismatches

### 10.1 Open Questions (`[UNKNOWN]` / `[PROPOSED]`)
1. `[UNKNOWN]` **Messaging persistence**: Does messaging (`conversations`, `messages`) remain local/in-memory in Milestone 2 or move to Firestore/Socket.io?
2. `[UNKNOWN]` **Firebase Emulator vs Deployed Functions**: Will Milestone 2 run against the Firebase Emulator Suite or deployed Cloud Functions, and do deployed Cloud Functions require a paid (Blaze) plan?
3. `[UNKNOWN]` **CV File Storage (blocking US4 if unresolved)**: `PROPOSAL.md:63` mentions uploading CVs, and `JobSeekerProfile.cvUrl` / `Application.cvReference` store references, but Firebase Storage may require a payment card (`[DECISION]` prohibits services needing a payment card). `[PROPOSED]` fallback for M2: store an external CV link (URL) or local/picked file metadata (`cvFileName` + `cvReference` string) until team confirms whether a free storage tier or external URL is used.
4. `[UNKNOWN]` **AI Summary (US3)**: `PROPOSAL.md:195` schedules AI summary for Final Submission (Week 14), while `Application.aiReview` already exists on the Dart model `[VERIFIED lib/features/applications/domain/models/application.dart:37]`. Confirm whether AI endpoints are out of scope for Milestone 2.

### 10.2 Every Dart-vs-Contract Mismatch

| Area | Dart Model / Code (`[VERIFIED]`) | Contract / Proposal / Firestore (`[PROPOSED]` / `[VERIFIED]`) | Mismatch |
| --- | --- | --- | --- |
| `User` | `fullName` `[VERIFIED lib/features/authentication/domain/models/user.dart:14]`, no `createdAt`/`updatedAt` | `PROPOSAL.md:95` uses `name` `[VERIFIED PROPOSAL.md:95]`; contract adds `createdAt`, `updatedAt` | Field name `fullName` vs `name`; extra timestamps in DB. |
| `UserRole` | Two enums: `user.dart:5-8` `[VERIFIED lib/features/authentication/domain/models/user.dart:5-8]` (2 values) and `app_providers.dart:7-11` `[VERIFIED lib/core/providers/app_providers.dart:7-11]` (3 values incl. `guest`) | Wire/Firestore has only `"jobSeeker"` and `"employer"` | Duplicate enum definitions in Dart. |
| `JobSeekerProfile` | `userId`, `phone`, `bio`, `skills`, `education`, `experience`, `cvUrl` `[VERIFIED lib/features/profile/domain/models/job_seeker_profile.dart:8-14]` | `PROPOSAL.md:97` has `id`, `userId`, `skills`, `education`, `experience`, `location`, `cv` `[VERIFIED PROPOSAL.md:97]`; contract adds `updatedAt` | Dart has `phone`, `bio`, `cvUrl` instead of `id`, `location`, `cv`. |
| `EmployerProfile` | `employerId` `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:9]`, `industry`, `location`, `website`, `phone`, `logoUrl` `[VERIFIED lib/features/employer/domain/models/employer_profile.dart:11-16]` | `PROPOSAL.md:99` has `id`, `userId`, `companyName`, `description`, `address`, `logo` `[VERIFIED PROPOSAL.md:99]` | Dart uses `employerId` (not `id`/`userId`), `location` (not `address`), `logoUrl` (not `logo`), and adds `industry`, `website`, `phone`. |
| `Job` vs Vacancy | `Job` model `[VERIFIED lib/features/jobs/domain/models/job.dart:7-22]` has no `status`; `JobLocalDataSource` `[VERIFIED lib/features/jobs/data/datasources/job_local_datasource.dart:5]` and `EmployerLocalDataSource` `[VERIFIED lib/features/employer/data/datasources/employer_local_datasource.dart:7]` are separate lists | `PROPOSAL.md:101` has `category`, `status` `[VERIFIED PROPOSAL.md:101]`; contract proposes single `jobs` collection + `status` | Missing `status` (and `category`) in Dart `Job`; separate local datasources in M1. |
| `Application` | `Application` `[VERIFIED lib/features/applications/domain/models/application.dart:26-39]` has no `employerId` or `applicantName` | Contract requires `employerId` copied from `jobs/{jobId}`; `PROPOSAL.md:103` uses `jobSeekerId`, `cvUrl` `[VERIFIED PROPOSAL.md:103]`; `ApplicantsScreen` currently renders `application.applicantId` `[VERIFIED lib/features/employer/presentation/screens/applicants_screen.dart:69,82]` | Missing `employerId` in Dart `Application`; `PROPOSAL.md` uses `jobSeekerId`/`cvUrl` vs Dart `applicantId`/`cvReference`/`cvFileName`. |
| `ApplicationRepository` | `application_repository.dart:3-13` `[VERIFIED lib/features/applications/domain/repositories/application_repository.dart:3-13]` has no `getApplicationsByJob` and no `updateApplicationStatus`; `ApplicantsScreen` filters `applicationsProvider` in memory `[VERIFIED lib/features/employer/presentation/screens/applicants_screen.dart:16,26-28]` | US6 `[VERIFIED MILESTONE.md:43]`, `GET /applications/job/:jobId`, and `PATCH /applications/:applicationId/status` require job-scoped query and status updates | Missing both repository methods in Dart. |
| `SavedJob` | `id` `[VERIFIED lib/features/saved_jobs/domain/models/saved_job.dart:8]` | Contract proposes `id = "{uid}_{jobId}"` | Dart model does not enforce composite ID format. |
| `Notification.type` | `String` `[VERIFIED lib/features/notifications/domain/models/notification.dart:12]`; UI switches on `'application_status'`, `'message'`, `'job_alert'` `[VERIFIED lib/features/notifications/presentation/widgets/notification_type_badge.dart:47-68]`; sample data uses `'system'` `[VERIFIED lib/features/notifications/data/sample_data/sample_notifications.dart:47]` | Contract standardizes those string values | Untyped `String` in Dart; `'system'` falls through to `default:` in UI badge. |
| `Job.employmentType` | `String` `[VERIFIED lib/features/jobs/domain/models/job.dart:15]`, UI uses `'Full-time'`, `'Part-time'`, `'Contract'`, `'Internship'`, `'Remote'` `[VERIFIED lib/features/employer/presentation/screens/post_vacancy_screen.dart:198-202]` | Contract standardizes those string values | Untyped `String` in Dart. |
| JSON Serialization | All 10 Freezed models lack `fromJson`/`toJson` (`pubspec.yaml` lacks `json_serializable` `[VERIFIED pubspec.yaml:10-27]`) | REST API & Firestore require JSON/Map serialization | Must add `fromJson` or data-layer mappers. |

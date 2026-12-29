# JobHub

JobHub is a Flutter job-search and recruitment app for job seekers and employers. Its Android builds support distinct development and production application IDs. Firebase Authentication, Firestore, and an Express API hosted with Firebase Functions provide the backend integrations.

## Features

- Email/password sign-in and registration with job-seeker and employer roles.
- Browse, search, view, and map nearby job listings.
- Submit applications and review application status.
- Employer vacancy management and applicant review.
- Job-seeker and employer profile screens.
- Saved jobs and notifications backed by Cloud Firestore.
- Local preferences for app appearance and settings.
- Messaging screens are present, but currently use an in-memory repository and are not backed by a production messaging API.

## Technology

- Flutter and Dart (`>=3.3.0 <4.0.0`).
- Riverpod for dependency injection and state management.
- `go_router` for navigation and route guards.
- Freezed models for immutable feature-domain data.
- Firebase Core, Authentication, and Cloud Firestore.
- Express on Firebase Cloud Functions (Node.js 20) and Firebase Admin SDK.
- REST API access via `package:http`; `shared_preferences` for local settings and cached job data.

## Architecture

Features are grouped by domain under `lib/features/`. Each feature separates presentation, domain models/repositories, and data sources/repository implementations. Shared networking, routing, providers, and theme code is under `lib/core/`.

```mermaid
flowchart TD
  UI[Flutter screens] --> RP[Riverpod providers]
  RP --> Repo[Feature repositories]
  Repo --> Auth[Firebase Auth]
  Repo --> Firestore[Cloud Firestore]
  Repo --> API[ApiClient / REST]
  Repo --> Local[Local preferences and job cache]
  API --> Express[Express API]
  Express --> Admin[Firebase Admin SDK]
  Admin --> Firestore
```

## Screenshots

There are no captured application screenshots in the repository yet. The images in `assets/images/` are onboarding/auth illustrations, not screenshots. Add genuine screen captures under `docs/screenshots/` and link them here when available.

## TA setup and verification

---

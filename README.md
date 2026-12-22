# JobHub

An app that helps employers and job seekers to connect and match on job opportunities so that hiring and finding work becomes quick and simple.

---

## Milestone 2 — TA Setup & Verification Guide

### 1. Prerequisites
- **Flutter SDK**: Dart `>=3.3.0 <4.0.0` (matching `pubspec.yaml`)
- **Node.js**: `20` (matching `functions/package.json` `"engines": { "node": "20" }`)
- **Java (JRE/JDK 11+)**: Required if running the Firebase Firestore Emulator locally
- **Firebase CLI**: `npm install -g firebase-tools` (or run via `npx firebase-tools` / `test/firestore_rules` devDependencies)

### 2. Environment Setup (No Secrets Committed)
Copy the example environment files locally before running the backend or app. Never commit `.env`, `functions/.env`, or Firebase service account JSON keys (`*serviceAccount*.json`, `firebase-adminsdk-*.json`).

```bash
cp .env.example .env
cp functions/.env.example functions/.env
```

- Root `.env.example` documents `API_BASE_URL`, `FIREBASE_PROJECT_ID`, `FIREBASE_API_KEY`, `FIREBASE_AUTH_DOMAIN`, and emulator host variables.
- `functions/.env.example` documents `NODE_ENV=development` (Firebase Emulator injects `GCLOUD_PROJECT`, `FIRESTORE_EMULATOR_HOST`, and `FIREBASE_AUTH_EMULATOR_HOST` automatically; avoid `FIREBASE_*` keys in `functions/.env`).

### 3. Install Dependencies
```bash
# Flutter dependencies
flutter pub get

# Backend (Cloud Functions / Express) dependencies
cd functions && npm install && cd ..

# Firestore security rules test dependencies
cd test/firestore_rules && npm install && cd ../..
```

### 4. Running with Firebase Emulator Suite & `--dart-define=API_BASE_URL`
`firebase.json` configures the Firebase Emulator Suite on:
- **Auth Emulator**: `127.0.0.1:9099`
- **Functions Emulator**: `127.0.0.1:5001`
- **Firestore Emulator**: `127.0.0.1:8080`
- **Emulator UI**: enabled

Start the emulators from the repository root:
```bash
npx firebase-tools emulators:start --project jobhub-smny
```

Run the Flutter app pointing to the backend URL via `--dart-define=API_BASE_URL=...`:
```bash
# Android Emulator (default in ApiClient)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5001/jobhub-smny/us-central1/api

# Host / Linux / iOS Simulator / Physical device (adjust host as needed)
flutter run --dart-define=API_BASE_URL=http://localhost:5001/jobhub-smny/us-central1/api
```

### 5. Test & Seed Accounts
When running against the Firebase Auth + Firestore Emulators (or a fresh Firebase project):
1. **Register or sign in via the app's Auth screen**:
   - **Job Seeker account**: Register with any email/password (e.g. `seeker.test@jobhub.local` / `Password123!`) and select **Job Seeker** (`POST /auth/register` creates `users/{uid}` with `role: "jobSeeker"`).
   - **Employer account**: Register with any email/password (e.g. `employer.test@jobhub.local` / `Password123!`) and select **Employer** (`POST /auth/register` creates `users/{uid}` with `role: "employer"` and optionally seeds `employerProfiles/{uid}`).
2. **Pre-seeded Emulator UI option**: You can also create users in the Firebase Emulator UI (`http://127.0.0.1:4000/auth`) and corresponding `users/{uid}` documents in Firestore (`role: "jobSeeker"` or `"employer"`).

### 6. Running All Verification Suites
```bash
# 1. Flutter static analysis (strict)
flutter analyze --fatal-infos

# 2. Flutter unit, repository, integration, and widget tests
flutter test

# 3. Backend Express API & middleware tests
cd functions && npm test && cd ..

# 4. Firestore security rules tests (requires Java + Firestore Emulator)
cd test/firestore_rules && npm test && cd ../..
```

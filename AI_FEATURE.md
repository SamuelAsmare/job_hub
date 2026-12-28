# AI job description summary

## User flow

Job details includes an **AI Summary** card. The first request in a screen session shows a consent prompt explaining that the job title, description, and requirements go to the JobHub API and its configured AI provider. Declining makes no request and leaves the full job description available. Consent is requested again after leaving and reopening the screen.

After consent, the card shows a loading indicator, then a summary with an always visible **AI-generated summary** disclosure. Failures show a short message and retry action. The API also returns a deterministic summary derived from the submitted job text when the AI provider is not configured, times out, or returns an error; that response is visibly identified as a fallback.

## Architecture and data flow

`AiSummaryRepository` is the domain boundary. `AiSummaryRepositoryImpl` posts the job ID and displayed job fields to `POST /jobs/:jobId/summary`, using a Firebase ID token in the Authorization header. Riverpod provides the repository and HTTP client. The details screen renders `AiSummaryCard` and does not call an AI provider directly.

The Express endpoint verifies the Firebase token with Firebase Admin before validating job input. The OpenAI credential is read only from the server environment. The backend requests JSON containing an overview, key requirements, and skills, validates its shape, and uses a bounded fallback if the upstream service fails or times out. Invalid, missing, closed, or oversized jobs receive 404.

The endpoint currently summarizes the job fields submitted by the signed-in client. Before production launch, connect the endpoint to the authoritative Firestore job document and derive its open/closed state there; the current Flutter job feed is local sample data. Never treat client supplied job state as authoritative for a production listing.

## Configuration

- `OPENAI_API_KEY`: server only; do not add a real value to source control or the mobile app.
- `OPENAI_MODEL`: optional; defaults to `gpt-4o-mini`.
- `API_BASE_URL`: Flutter compile-time define. For the Android emulator the default is `http://10.0.2.2:3000`. Set it to the deployed API base URL for production (append `/api` when using the Firebase Functions `api` export).
- Local REST server requires Application Default Credentials for Firebase token verification. Configure the Firebase emulator or authenticated Google Cloud credentials in the server environment.

## Run and verify

From `functions/`, install dependencies with `npm ci`, then set server environment variables and start with `npm start`. `GET /health` is a public health check. `POST /jobs/:jobId/summary` requires a Firebase ID token and JSON `{ "job": { "title": "...", "description": "...", "requirements": [] } }`.

Flutter can target the local API with `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`. Firebase authentication must be active for the ID token protected route.

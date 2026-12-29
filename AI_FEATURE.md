# AI job summary and resume review

## User flow

Job details includes an AI Summary card. A consent prompt explains which
job fields are sent to the configured AI service. Declining leaves the
original job description available. A generated summary is labeled, and
a deterministic fallback is labeled when the provider is unavailable.

## Resume review

On Apply for Job, select a PDF or DOCX up to 2 MB or paste resume text.
After explicit consent, JobHub extracts the text and sends it to Groq with
the target job context. The review provides strengths, concrete improvements
and job-specific tips. Scanned PDFs may require pasted text.

## Architecture

The Flutter repository calls POST /jobs/:jobId/summary with a Firebase
ID token. The backend authenticates the request and reads the open job
from Firestore using its ID. Client-supplied job text is ignored. The
server sends the stored title, description and requirements to Groq when
a key is configured. Missing or closed jobs return 404.

## Local configuration

For local testing, set GROQ_API_KEY in functions/.secret.local or functions/.env.
For a deployed function, configure the GROQ_API_KEY Firebase secret with
firebase functions:secrets:set GROQ_API_KEY before deployment.
Optionally set GROQ_MODEL. Keep real credentials out of Git.
The default Flutter API URL points at the local Android emulator gateway
and Firebase API port 5001. Use API_BASE_URL to override it.

Run start-emulators.ps1 from the project root for local Auth, Firestore
and the Express API. Run Flutter with
flutter run --dart-define=USE_FIREBASE_EMULATORS=true.

## Verification

Run npm test inside functions and flutter test from the project root.
Job summaries use a labeled fallback when the key is absent or the provider fails.
Resume review reports an error and can be retried when Groq is unavailable.

# Privacy Checklist — JobHub

## Passing
- [x] Authentication handled via Firebase Auth ID tokens (`Authorization: Bearer <token>`) verified server-side.
- [x] `firestore.rules` denies all direct client reads/writes by default (`allow read, write: if false;`) and restricts `savedJobs` and `notifications` to `request.auth.uid`.
- [x] Backend endpoints enforce role checks (`requireRole`) and resource ownership (`employerId == uid`, `applicantId == uid`).
- [x] Employers can only view a job seeker's profile (`GET /profile/seeker/:userId`) if that seeker has applied to one of the employer's jobs.
- [x] Error responses in production (`NODE_ENV=production`) hide internal stack traces and unexpected error details.
- [x] No `.env` files or service account credentials are tracked in Git.

- [x] Location rationale and city search are available before requesting GPS coordinates.

## Data safety

| Data | Purpose | Storage | Shared with | Deletion and retention |
| --- | --- | --- | --- | --- |
| Email, name, user ID, role | Sign-in and account access | Firebase Authentication and Firestore `users` | Firebase/Google; authorized JobHub backend | No automatic deletion or account deletion flow implemented |
| Phone, bio, skills, education, experience, CV reference | Profile and applications | Firestore `jobSeekerProfiles` | Firebase/Google; employers with an application can view the profile | Retained until updated or manually removed; no retention schedule implemented |
| CV file reference, cover letter, application status | Review applications | Firestore `applications` | Firebase/Google; the vacancy's employer | No automatic expiry or user deletion flow implemented. A selected local file path is a reference and may be inaccessible on another device |
| Vacancy details, location and coordinates | Publish and discover jobs | Firestore `jobs` | Firebase/Google; job seekers | Retained until vacancy removal or backend cleanup |
| Device coordinates | Search nearby jobs after permission | Sent to the REST API as search parameters; no dedicated location history is stored by this feature | JobHub backend; map tile requests go to OpenStreetMap tile servers | No location history retention configured; infrastructure logs may retain request metadata |
| Saved jobs and notifications | Bookmarks and updates | Firestore savedJobs, notifications | Firebase/Google; authorized JobHub backend | No automatic expiry implemented; saved jobs can be removed |
| Conversation messages and messaging permission | Discuss an application after employer approval | Firestore conversations, messages and application permission | The applicant and owning employer; authorized JobHub backend | Retained until backend cleanup; disabling permission blocks further chat access |
| Job title, description and requirements | Generate a job summary after consent | Firestore job record; sent to Groq by the backend when configured | Groq when a summary is requested | No separate summary-input collection; provider and infrastructure retention depend on their settings |
| Resume text or selected PDF/DOCX | Provide optional, job-specific resume feedback | Sent to JobHub for extraction and processing; no dedicated review storage | Groq receives extracted text after consent | Provider and infrastructure retention depend on their settings; users can remove personal details by pasting text instead |
| Theme, recent searches, cached jobs | Preferences and faster browsing | Device shared preferences / SQLite | No separate third party for local storage | Remain on the device until cleared or app data is removed |

Location permission is optional. Users can search by city without granting it.
Deployment owners must set retention periods and review provider policies before production use.

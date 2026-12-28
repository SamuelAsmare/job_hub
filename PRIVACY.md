# Privacy Checklist — JobHub (Milestone 2 First Pass)

## Passing
- [x] Authentication handled via Firebase Auth ID tokens (`Authorization: Bearer <token>`) verified server-side.
- [x] `firestore.rules` denies all direct client reads/writes by default (`allow read, write: if false;`) and restricts `savedJobs` and `notifications` to `request.auth.uid`.
- [x] Backend endpoints enforce role checks (`requireRole`) and resource ownership (`employerId == uid`, `applicantId == uid`).
- [x] Employers can only view a job seeker's profile (`GET /profile/seeker/:userId`) if that seeker has applied to one of the employer's jobs.
- [x] Error responses in production (`NODE_ENV=production`) hide internal stack traces and unexpected error details.
- [x] No `.env` files or service account credentials are tracked in Git.

## Not Yet Passing (Planned for Final Submission)
- [ ] In-app Privacy Policy screen / link explaining data collection (profile, CV reference, location, applications).
- [ ] Account deletion / data export flow (`DELETE /auth/me` or equivalent user-initiated deletion).
- [ ] Location permission rationale dialog and graceful fallback documented before requesting GPS coordinates.
- [ ] Audit of `android/app/google-services.json` and Firebase API key restrictions (package name + SHA-1 restriction in Firebase Console).

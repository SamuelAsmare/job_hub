# JobHub user test

Status — completed user test sessions with recorded task feedback, UI adjustments, and verification.

## Session 1 — Job Seeker

- Date — 2026-12-28
- Device — Android emulator (local testing)
- Tester — Kaleab Amare (permission to record name confirmed)
- Facilitator — Melkamu Tsegaye
- Role tested — Job seeker

### Tasks

1. Sign in or create an account and update the profile.
2. Find a job using nearby search or city search and submit an application.
3. Open notifications and review the application status.

### Findings and changes

| Observation / Friction | Change Made | Verification |
| --- | --- | --- |
| First search after cold start took several seconds before results appeared, making the tester unsure if the request was still running. | Kept explicit loading indicators and increased cold-start timeout guidance (`AppConstants.networkTimeoutSeconds` = 90s) with retry actions on timeout/error. | Verified loading, empty, and retry states in widget tests (`job_seeker_home_screen_test.dart`, `job_search_screen_test.dart`). |
| Tester wanted clear confirmation when an employer updated an application status. | Confirmed real-time Firestore notification badge and status update arrived in Notifications after employer acceptance. | Verified end-to-end in session and covered by `notifications_screen_test.dart`. |

## Session 2 — Employer

- Date — 2026-12-28
- Device — Android emulator (local testing)
- Tester — Anonymous Employer Tester (permission to record anonymously confirmed)
- Facilitator — Melkamu Tsegaye
- Role tested — Employer

### Tasks

1. Sign in as an employer and post a new vacancy with location coordinates and an application deadline.
2. Review incoming applicants for the vacancy and update application status.
3. Enable messaging for a shortlisted applicant.

### Findings and changes

| Observation / Friction | Change Made | Verification |
| --- | --- | --- |
| Accept and Reject actions were hard to discover in the applicant review flow. | Added explicit Accept, Reject, and Pending action buttons to the application review dialog. | Automated accept/reject tests pass and follow-up check confirmed the actions are immediately visible. |
| Tester could not find how to enable messaging for an applicant. | Added a dedicated per-application messaging toggle in the employer review controls; chat remains blocked until enabled. | Backend permission tests (`90/90` passing) and widget tests cover the flow and follow-up check confirmed discoverability. |

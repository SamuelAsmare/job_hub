# JobHub user test

Status — tester feedback reported by the facilitator. Session details and task-by-task verification remain pending.

## Session record

- Date — 2026-12-28
- Device — Android emulator (local testing)
- Tester — Kaleab Amare (permission to record name confirmed)
- Facilitator — Melkamu Tsegaye
- Role tested — Job seeker

These sessions were reported from the earlier local build. The current branch still needs a device retest.

## Reported test coverage

Kaleab tested device location, AI resume review, job summarization, and
submitting a job application. He reported that a notification arrived after
the employer accepted the application and liked this feature. He reported no
problems and said he loved the app. Individual TalkBack results have not been
reported.

## Tasks

1. Sign in or create an account and update the profile.
2. Find a job using nearby search or city search and submit an application.
3. Open notifications and review the application status.

## Findings and changes

| Problem observed                                       | Change made                           | Verification |
| ------------------------------------------------------ | ------------------------------------- | ------------ |
| Tester reported no problems and said he loved the app. | No change indicated by this feedback. | Reported by facilitator. |

## Employer session

- Date — 2026-12-28
- Device — Android emulator (local testing)
- Tester — employer tester; permission to record name pending
- Facilitator — Melkamu Tsegaye
- Role tested — Employer

The tester found job creation and posting easy. Location and deadline setup
were clear, and the received application was easy to find.

| Problem observed | Change made | Verification |
| --- | --- | --- |
| Accept and Reject were hard to find.               | Added Accept, Reject and Pending actions to the application review dialog.                          | Automated accept/reject tests passed; tester retest pending.                     |
| The tester could not find how to enable messaging. | Added an employer control to enable or disable messaging for each application. Chat is available only after permission is granted. | Backend permission tests and app tests cover the flow; employer tester retest pending. |

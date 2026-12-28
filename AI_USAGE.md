# AI Usage — JobHub (Milestone 2)

## 1. AI Tools Used

- **ChatGPT:** Used for understanding Flutter concepts, discussing software architecture, explaining Riverpod, Freezed, and GoRouter, troubleshooting errors, and improving project documentation.
- **GitHub Copilot:** Used for recommendations, code explanations, navigation guidance, and assistance in understanding existing code.
- **Claude:** Used for additional explanations, architectural suggestions, and problem-solving.
- **Gemini:** Used for additional explanations, architectural suggestions, and problem-solving.

## 2. How AI Was Used

- **Architecture and Project Structure:** AI tools provided recommendations for organizing the project using feature-first architecture with `lib/core/` and `lib/features/`.
- **Navigation and Routing:** AI tools helped explain GoRouter configuration, authentication flow, role-based navigation, and route management.
- **State Management:** AI tools provided explanations and recommendations about Riverpod providers, repository patterns, and Freezed models.
- **UI and User Experience:** AI tools offered suggestions for improving screen layouts, navigation, consistency, and application usability.
- **Testing and Debugging:** AI tools assisted in understanding test failures, diagnosing errors, interpreting analyzer warnings, and suggesting possible solutions.
- **Documentation:** AI tools helped organize and improve `PROPOSAL.md`, `MILESTONE.md`, and `AI_USAGE.md`.

## 3. Verification and Team Responsibility

- AI tools were used for recommendations, explanations, and guidance, not for generating project source code.
- All implementation decisions and code changes were made and reviewed by team members.
- The team verified the implementation using `flutter analyze --fatal-infos` and `flutter test`.
- The final test run completed successfully with **132 passing tests**.
- Static analysis completed with **no issues found**.
- No secrets, credentials, or private user data were intentionally shared with AI tools.
- Each team member is responsible for understanding, explaining, testing, and maintaining their contributions during the individual oral assessment.

## 4. Milestone 2 AI feature contribution

- AI assistance was used to draft and refine the new Express summary endpoint, Flutter repository/provider/card, automated tests, and `AI_FEATURE.md` / `DECISIONS.md`. The author remains responsible for reviewing and understanding each change.
- The implementation was adapted to the repository's actual structure: this checkout had no Express source, no `functions/package.json`, and no Flutter REST client. The existing jobs are local sample data and authentication is local; the endpoint therefore verifies Firebase ID tokens and receives the displayed job fields in its request.
- An integration limitation found during implementation is that server-side closed-job validation cannot be authoritative until the endpoint reads the Firestore job document. `AI_FEATURE.md` documents this before production use.
- The upstream service failure path uses a deterministic fallback. A visible UI note marks the fallback and the card always discloses AI-generated content.
- **AI-use level:** Level 3 (AI-assisted implementation with human review and project-specific adaptation).
- **Verification:** `node --test` in `functions/` passed all 5 backend tests. The targeted Flutter repository and widget test command passed all 7 tests, covering token/auth behavior, server/offline failures, consent accepted/refused, disclosure, loading, and retry.

## 5. Responsible Use of AI

AI tools served as learning and development assistants rather than replacements for team members' work. They helped the team understand technical concepts, evaluate different approaches, solve problems, and make informed development decisions. The team remained responsible for the implementation, verification, and final results.

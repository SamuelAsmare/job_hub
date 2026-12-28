# Architecture and design decisions

1. **Keep AI behind `AiSummaryRepository`.** The UI depends on a domain interface, and the REST implementation can be replaced or faked without changing job details. This keeps network behavior out of the widget and makes consent, error, and disclosure states testable.
2. **Proxy AI requests through the Express backend.** Provider credentials stay in server environment variables. The endpoint verifies Firebase ID tokens and returns a small structured response rather than exposing an AI key in the mobile binary.
3. **Use a bounded deterministic fallback.** When the AI service is missing or unavailable, users still get a clearly labeled extract from the job's supplied requirements and description. This keeps an upstream outage from making the feature unusable.
4. **Ask for consent immediately before the first request.** The prompt names the fields sent and supports refusal without blocking access to the full job listing. Consent is scoped to the current job-details screen session.
5. **Require visible AI disclosure.** Every displayed generated or fallback summary includes a persistent label so users can distinguish it from the employer's original description.
6. **Send the currently displayed job fields to the API.** The existing app job repository reads local sample data and there is no deployed Firestore job source in this checkout. The API validates payloads and has a seam for job validation, but production must load authoritative job documents server-side before relying on closed-job checks.

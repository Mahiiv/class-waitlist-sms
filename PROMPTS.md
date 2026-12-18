# Prompt trace

The assignment was supplied to Codex in one brief. No Antigravity session was available. The following are verbatim excerpts in their original order. The deployment request followed the brief and the repository URL was supplied separately.

> Draft the definitive database schema (ERD) and outline the API contracts. No feature code yet—just architectural planning.

> Feed the Acceptance Criteria and NFRs above to Antigravity.

> Instruct the AI to **write the test suite first** (using Jest or Vitest) to verify these criteria.

> Once the tests are written (and failing), instruct the AI to write the actual implementation to make the tests pass.

> in this create a new repo on github named the repo accoding to the project name in short if you can't do this let me know then  i will create the repo and you do the rest deployment and all stuff if you dont have the access ask me whatever you require

> https://github.com/Mahiiv/class-waitlist-sms

## Execution record

1. Wrote the three Vitest checks before drafting the artifacts. All three failed because the schema, API contract and acceptance plan were absent.
2. Added PostgreSQL DDL, the acceptance scenarios and OpenAPI contract. All three checks passed. ESLint passed with zero warnings.
3. Documented the ERD and transaction boundaries and prepared a static review page. The capstone scope defers feature implementation.

## Antigravity handoff prompts

These are proposed prompts for a separate session. They have not been executed.

1. “Read README.md and public/acceptance.md. Write Vitest tests first for each listed case. Use a fake clock and a local Twilio mock. Report the failing assertions without implementing any features.”
2. “For Capstone 1 only, reconcile public/schema.sql and public/openapi.json with the ERD and architecture tests. Verify duplicate handling, FIFO ordering, idempotency and failure responses. Stop before feature code.”
3. “After feature work is authorized, implement only the behavior specified by the failing tests. Run lint, tests, keyboard checks, slow 3G and offline scenarios, and Lighthouse. Record evidence for each result.”

If a regression occurs, append the actual error and the exact correction prompt to this log before retrying.

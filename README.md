# Class Waitlist SMS

**Capstone 1 · Database design and API contracts · Twilio mock**

When a cancellation frees one seat, the first eligible person gets one time-limited offer. A simulated SMS records delivery. Staff must confirm acceptance before the booking count changes.

[Database schema](public/schema.sql) · [OpenAPI 3.0.3](public/openapi.json) · [Acceptance plan](public/acceptance.md) · [Prompt log](PROMPTS.md)

## Entity relationships

```mermaid
erDiagram
  classes ||--o{ entries : queues
  entries ||--o| jobs : triggers
  jobs ||--o{ attempts : records
  classes {
    int id PK
    string title
    timestamp starts_at
    int capacity
    int booked
  }
  entries {
    int id PK
    int class_id FK
    string phone
    timestamp consented_at
    timestamp joined_at
    string state
  }
  jobs {
    int id PK
    int entry_id FK,UK
    string state
    timestamp created_at
    timestamp due_at
    timestamp expires_at
    string mock_sid UK
  }
  attempts {
    int job_id PK,FK
    int attempt_no PK
    timestamp tried_at
    string outcome
  }
  receipts {
    uuid actor_id PK
    uuid request_key PK
    string request_mac
    int status
    json response
    timestamp recorded_at
  }
```

Each class represents one scheduled session. A waitlist entry can have one job, and a job can have up to three attempts. Receipts are independent because retries can target any write. Staff identities come from the authentication service.

## Dispatch rules

1. **Join.** Staff select a full upcoming class. Require explicit SMS consent and a normalized international phone number. Stamp consent on the server. Reject duplicate active entries with 409. A person who leaves may rejoin at the back.
2. **Release.** Lock the class row for every mutation. Booked seats include external bookings and accepted offers. Release an external booking only when booked exceeds the count of accepted entries. Withdrawing an accepted entry decrements booked instead. Cancel pending jobs on withdrawal.
3. **Reserve.** Run a tick every 15 seconds and after a release, withdrawal or manual dispatch. Expire overdue offers first and cancel unsent jobs. Available seats equal capacity minus booked minus live offers. Select waiting entries by joined_at then id. Change each selected row to offered and insert one job in the same transaction. Hold until the earlier of 10 minutes or class start. At class start expire all remaining waiting and offered entries.
4. **Simulate.** Process due jobs under the same class lock. Recheck consent, state and deadline. The local mock returns success by default, with scripted outcomes in tests. Record the attempt and deterministic MOCK-{jobId} SID atomically on success. Never call a messaging provider. Retry temporary failures after 30 then 120 seconds. A permanent failure or third unsuccessful attempt makes the job dead and entry failed. Release its hold for the next tick. If a retry would miss the deadline, expire at the deadline without sending.
5. **Accept.** Only a sent, unexpired offer can be accepted. Under lock, check database time strictly before expiry, mark accepted and increment booked once. A sent job remains historical if the entry later expires or leaves. Cross-table capacity and state transitions require the future transaction layer.

## API guide

Use JSON under `/v1` with bearer authentication. Staff and managers may read and manage entries. Only managers create classes. Managers and a scoped scheduler can dispatch. Each POST requires a UUID `Idempotency-Key`.

| Method | Path | Input | Success |
|---|---|---|---|
| GET | /classes | None | 200 upcoming sessions |
| POST | /classes | title, starts_at, capacity, booked | 201 class |
| GET | /classes/{classId}/entries | Optional entryId filter | 200 masked list |
| POST | /classes/{classId}/entries | phone, consent | 201 entry |
| POST | /classes/{classId}/release | No body | 200 class |
| POST | /entries/{entryId}/decision | action = accept or leave | 200 entry |
| POST | /classes/{classId}/dispatch | No body | 200 counts for this tick |
| GET | /classes/{classId}/jobs | None | 200 job history |

For example, a dispatch with one open seat and two people waiting can return `{"offered":1,"sent":1,"failed":0,"retrying":0}`. The second person stays in line. With no work all counters are zero. Lists return `{"items":[]}` when empty.

**Replay.** Serialize requests by actor and key before taking the class lock. Compare a keyed digest of method, path and canonical body. Return the stored status and masked body on an exact replay. Reject changed payloads with 409. Commit the receipt with the mutation. Roll back both on failure. Retain receipts for 24 hours and require a refresh before retrying older actions.

**Errors.** Return 400 for malformed requests, 401 for missing identity, 403 for forbidden actions, 404 for missing resources, 409 for conflicts, 422 for invalid fields and 503 for transient failures. Example 422 response follows.

```json
{"code":"INVALID_INPUT","message":"Check the highlighted fields.","fields":{"phone":"Enter a country code and 8 to 15 digits in total."}}
```

**Data handling.** Use UTC timestamps, parameterized queries and server-side validation. Trim text and reject markup, control characters and invalid formats before storing state. Keep raw phones in the restricted entries table only, encrypt storage and expose only the last four digits. Use synthetic numbers for this exercise. No real SMS credentials are needed.

## Review and verification

Open public/index.html locally or serve the public directory as static documentation. With Node 22, run `npm ci`, `npm test` and `npm run lint`. Vitest validates the OpenAPI document, exercises PostgreSQL constraints in PGlite and checks the acceptance plan. The first run failed all three checks before the files existed.

The dispatch timing, retry schedule and hold length are proposed defaults. This phase contains no running API, staff UI or background worker. Browser behavior, concurrency, analytics and Lighthouse remain implementation gates.

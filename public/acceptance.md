# Acceptance plan

Run these scenarios during implementation with a fake clock, a fresh database and a local mock. The architecture tests currently check the contracts, selected database constraints and presence of these review cases. Browser checks remain pending.

| Case | Action and expected evidence |
|---|---|
| Primary task | Choose a full class, enter a synthetic international phone and confirm consent. Show one waiting entry immediately after 201. Release one seat and run dispatch. Show one sent mock job with a masked destination. Verify zero requests to Twilio. |
| FIFO | Join A then B at the same time. Race two dispatchers for one seat. Only the lower entry ID gets an offer. Accept once and verify booked equals capacity. |
| Expiry | Advance to the exact deadline. Reject acceptance with 409, expire A and offer the seat to B. Never send after class start. |
| Retry | Simulate temporary, temporary, success. Expect three attempts at 0, 30 and 150 seconds and one SID. Repeat with three failures and verify release. Leave before retry and verify silence. |
| Empty | Clear the list and then search for an absent ID. Both return 200 with an empty items array. Announce “No data found” and offer Clear search. |
| Connectivity | Throttle to slow 3G. Show a visible spinner and live status immediately for every pending operation. Disable duplicate submit. Drop the response after commit. Keep the form in memory, label stale results, retry with the same key and verify one record. Never report offline success. |
| Invalid | Submit blank, malformed phone, missing consent and invalid capacity. Block submission, focus first error and use aria-invalid with aria-describedby, descriptive text and the approved red error border. Repeat against the API for 422 field errors. |
| XSS | Paste markup and control characters into every text field including search. Reject before application state, storage or logging. Validate again on server, bind SQL parameters and render plain text only. |
| Access | Require 401 without identity and 403 for unauthorized actions. Confirm masked responses and no phone numbers in logs or receipts. |
| Accessibility | Complete the flow by keyboard using Tab, Enter, Space and Shift+Tab. Check focus visibility, accessible names, screen reader announcements and 200% zoom. Save a Lighthouse accessibility report scoring 100/100 for each view before release. |
| Analytics | On each successful primary action, log exactly once per logical action even after replay. No ping on validation failure. Use the literal below. |

`[Analytics] User interacted with Class Waitlist SMS Notification Job (Twilio Mock)`

Use neutral design tokens with 16px control padding and 32px section gaps. Reserve the semantic error token for invalid fields. Give each control a visible label and an equivalent accessible name.

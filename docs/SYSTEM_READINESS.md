# Errandly functional audit — 2026-12-11

The core requester/runner workflow works against local PHP/MySQL. This is a school-project demo with several explicit simulations, not a finished live-money service. UI polish is not the only remaining work.

## Working and checked

| Feature | Evidence / scope |
| --- | --- |
| Registration and login | Real HTTP registration, duplicate-email/weak-password rejection, login and unverified-account posting restriction. Server creates the user ID. |
| Posting, accepting and status tracking | Server-authorized lifecycle and timestamped progress. Two independent HTTP accounts complete a task. |
| Chat | Actual database messages, participant isolation, pre-accept inquiry rules and blocking checks. |
| Purchase proof | Real uploaded receipt/item images and actual cost; required for positive purchase budgets before progress advances. |
| Delivery proof | Optional actual photo at arrival, before PIN handoff. Not every non-purchase task requires a delivery photo. |
| Private saved images | Requester and assigned runner download the same bytes after upload; another account and an unauthenticated request are denied. |
| Completion | Requester-only six-digit PIN, failed-attempt limits and reset, runner handoff verification, then requester confirmation. Confirmation releases the full runner fee once. |
| Wallet accounting | 1 CY = PHP 1 test conversion, 10% service fee/minimum 5 CY, separate peso budgets, earned-only cashout, one-time capped/expiring promo credits, refunds and duplicate-settlement protection. These are recorded balances, not real money transfers. |
| Profile text and privacy | Real HTTP persistence and rejection/privacy checks. Fixed the UI showing unsaved edits after a rejected save; profile/privacy displays now change only after confirmation. Failed edits keep the form draft. Avatar/greeting name parsing also handles extra whitespace and Unicode without crashing. |
| Cancellation and recovery | Cancellation requests, support/participant permissions, holds, compensation/refunds and duplicate decisions checked in database tests. |
| Public map services | A live geocoding query and live road-route response succeeded. Route estimates are not live runner tracking. |
| Native storage/startup | Two Android emulator integration cases passed in the prior native audit using real storage plugins: token/retry/logout persistence and first-use guide persistence with launch intro. Full physical-phone acceptance remains pending. |

## Simulated or not connected

- GCash/card top-ups, cash-outs, purchase-fund transfers and refunds are simulations. No payment provider is connected.
- Email/SMS codes and identity-document verification are simulated. There is no real identity verification service.
- Forgot password only simulates a reset email; it does not send mail or reset a password.
- Profile-photo and signup-ID attachment controls select sample markers, not actual image uploads. Actual errand proof uploads are implemented separately.
- Report submission text is saved, but its evidence attachment is a sample marker. General report status resolution is simulated; operational moderation/support setup is incomplete.
- Notifications are in-app alerts/history; closed-app push is not connected.
- There is no continuous live GPS tracing of runners. Existing maps provide selected pins, device location on request and route estimates.

## Deployment and device limitations

Apache/MySQL must be running for the local system. A local API health check returned HTTP 200 with MySQL storage. The test suite waits for health before running; it does not reset the database.

Current demo actions are intentionally restricted to CLI/localhost by requireDemo(). Physical phones or public hosting need an explicit controlled test-access configuration or real provider flows; do not remove this restriction casually. The existing emulator APK points at 10.0.2.2, which is not a physical-phone or public backend address. A phone-specific or online API URL must be configured for a phone build.

Physical-phone GPS/permissions, unreliable-network behavior, app upgrades and a full two-phone requester/runner flow still need acceptance testing. Release signing must use the project's private signing key; current artifacts are debug builds. Online hosting/database setup is separate.

## Repeat checks

With Apache/MySQL running, use tools/check-system.ps1 (pass -Flutter with the local Flutter executable when it is not on PATH). It runs the PHP/database suites, disposable two-session HTTP flow, analyzer and Flutter tests. -SkipFlutter runs backend checks only. Fixtures are rolled back or uniquely scoped and cleaned up.

The current audit passed 135 Flutter unit/widget tests, all 11 PHP/database/HTTP suites and a live map-provider check. The analyzer found no issues. Web and normal debug APK version 1.0.3+4 built successfully; the APK contains the native plugin registrant. Automated passing checks do not turn the simulations above into real services.

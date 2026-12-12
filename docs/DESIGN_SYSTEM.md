# Errandly visual system and verification

The existing Login/Requester Home design is the shared foundation. No new font,
palette, icon package or UI dependency was added. Data, authentication commands,
verification requirements and database schema are unchanged.

## Frontend audit

| Area | Inconsistency found | Resolution |
| --- | --- | --- |
| Welcome and Login | Large, heavy headings; separate theme defaults and pre-login role choice | Shared Poppins heading scale, colors and control styles; single credential form without role selection |
| Registration | Role question despite one account supporting both modes | Two steps: account details and profile/consent; new accounts start in Requester mode |
| Dashboard modes | Switching roles required signing out | Compact shared segmented control beneath the greeting; updates the dashboard and navigation for the same identity and wallet |
| Verification | Legacy card inside dashboard chrome, oversized icon, repeated actions | Dedicated onboarding screen with shared header/footer, live checklist and progress |
| Requester Home | Polished palette/surfaces existed only in local constants | Constants now reference the shared tokens; `HomeSurface` uses `AppSurface` |
| Runner Home / Find Errands | Page styling differed from root theme | Same app theme, palette, inputs, buttons and surfaces; these are the same discovery view in Runner mode |
| My Errands and Messages | Separate empty-state treatments | Shared `AppEmptyState`, badge and surface foundation |
| Wallet and Profile | Local surface/badge tokens | Existing layouts retained and mapped to shared surfaces, badges and typography |
| Safety Center | Correct newer styling but isolated tokens | Same shared theme/surfaces as registration, verification and dashboards |
| Headers, navigation, dialogs and sheets | Different greens, radii and text weights | Shared palette and theme; 48px minimum control targets retained |

## Tokens and shared components

- `lib/ui/design_tokens.dart`: existing primary `#2D5A49`, ink `#18362C`, muted
  `#626B66`, background `#FAF9F5`, sage `#E9F0E9`, border `#DDE3DD` and white surfaces.
  The existing accent and warning colors remain available for meaningful statuses.
- `AppSpace`: 4, 8, 12, 16, 24 and 32px spacing.
- `AppSize`: 16px standard radius, 8/12px small treatments, 18/24px icon sizes,
  48px minimum control target and 180ms motion. Onboarding content is capped at 480px;
  the existing 420px web-app viewport still applies to web routes.
- `AppText`: bundled Poppins, 24px page headings, 18px titles, 15px section titles,
  14px body and 12px supporting text. Monetary values and personal names retain
  their existing data-emphasis hierarchy.
- `design_components.dart`: `AppSurface`, `AppStatusBadge`, `AppEmptyState` and
  `ErrandlyWordmark`. Existing `Panel`, `HomeSurface`, `StatusPill`, `Empty` and
  `PageEmptyState` APIs delegate to this foundation. Legacy Panel shadows and 24px
  radii were removed rather than introducing a second card style.
- `theme.dart`: all theme entry points now resolve to the same foundation, covering
  primary/outline/text buttons, inputs, switches, chips, progress, dialogs, sheets,
  app bars and scrollbars. Legacy color aliases also resolve to the shared palette.
- `onboarding_scaffold.dart`: shared branded header, optional progress, one scroll
  area, safe areas and a primary action above the keyboard. Used by registration
  and verification. `AuthInput` remains the shared login/registration input.

## Verification behavior

The frontend integration changes are in `app.dart`, `auth.dart`,
`registration_page.dart` and `verification_page.dart`. Shared styling changes are
in `theme.dart`, `components.dart`, `requester_home.dart`, `page_widgets.dart`,
`page_header.dart`, `bottom_navigation.dart`, `runner_widgets.dart` and
`mascot_splash.dart`, alongside the new token/component/onboarding files above.
`safety_page.dart` also adapts blocked-user actions for enlarged text. Existing
screen layouts and data actions otherwise stay in place.

`ErrandlyApp` gates unverified accounts before creating the dashboard shell. The
Shell also guards direct callers. Verification never displays dashboard shortcuts,
wallet summaries, the floating Post control or bottom navigation.

Progress reads the current profile's identity/email/phone flags. Verify actions
preserve the previous prototype behavior of marking those flags locally. Completed
rows show a check instead of another action. Completion stays disabled until all
three flags are set, blocks repeat submissions and calls the existing `verify` API.
API errors remain visible and retryable. Successful verification returns through
the existing Requester/Runner mode flow. Back signs out without deleting the account.

## Limitations retained explicitly

- Identity checks, email codes and SMS verification are simulated. There is no live
  identity/OTP service. The page explains this prominently and success feedback says
  prototype verification. When the server disables demo mode, these actions remain
  unavailable instead of suggesting that real verification works.
- Profile/identity files in registration are local previews; no upload endpoint or
  document storage was added. Consent continues to be validated locally.
- Sample locations remain an optional, separately labeled demo setting. This does
  not request GPS access. The existing verify endpoint does not persist that demo
  preference; the server's returned account state remains authoritative.

## Review and checks

`test/verification_test.dart` covers standalone gating, both dashboard destinations,
actual progress, retained requirements, disabled demo mode, API loading/error/retry,
duplicate protection, logout, one scroll area, safe areas and 200% text scaling.
Registration tests cover the two-step flow, mode independence and consent gating.

`build/design-review/index.html` provides side-by-side captures of all major screens,
using bundled fonts/icons and test fixtures only. Application data sources were not
replaced. Existing navigation, account, wallet, messaging, safety and responsive tests
provide regression coverage for the shared styling changes.

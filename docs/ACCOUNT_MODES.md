# One account, two modes

Registration and login authenticate one identity without a role selector. New
accounts start in Requester mode. Eligible users switch between Requester and
Runner beneath the dashboard greeting. The existing animated shell updates the
dashboard and navigation in place, returns to Home and resets its scroll position.
Switching does not call login, register or logout.

## Data and permissions

- `users` has no exclusive account-role column. Both `errands.owner_id` and
  `errands.runner_id` reference the same user identity. No migration is required.
- The wallet remains keyed by `user_id`; mode changes do not write wallets or
  ledger entries. Profile, verification, messages, notifications, safety settings,
  blocked users and reports remain attached to that same identity.
- Posted and accepted histories use owner and assigned-runner IDs respectively.
  Ongoing transactions and per-account post drafts remain available after a switch.
- Profile ratings, reviews and completed counts are derived from the participant's
  role on each errand. Requester reputation in discovery/details uses requester
  reviews. Existing aggregate profile fields and review records are not rewritten;
  reviews without a matching errand cannot be assigned to a mode.
- Existing wallet activity filters separate requester spending from runner earnings;
  All activity retains access to the entire account ledger.
- Server commands enforce identity, verification, task ownership, assigned runner,
  blocked relationships and task state. Active UI mode is never an authorization
  credential. Support access continues to use the server's support-user allowlist.
  Switching modes cannot authorize self-acceptance or bypass verification.

## Persistence and existing limits

The existing device preference document/key and legacy `roles` map are reused.
The map stores a per-account boolean view preference, not an account permission.
Saved mode is restored on credential login and session restoration. Accounts with
no saved preference start as Requester. Storage failures leave the selected mode
usable for the session and show the existing retry/error surface.

- Mode persistence is per device/browser; there is no server preference endpoint
  for synchronization across devices.
- The backend has no Runner availability setting or endpoint. No nonfunctional
  availability toggle was added. Existing discovery and accepted-job behavior stays
  in use.
- Registration image uploads and real identity/email/SMS verification retain their
  existing limitations, described in [registration notes](REGISTRATION.md).
- The development demo entry always opens Anna's existing account and restores its
  saved mode. Demo fixture helpers still support other identities for testing.

## Modified implementation

| Files | Change |
| --- | --- |
| `lib/ui/auth.dart`, `registration_page.dart` | Role-neutral entry forms and registration copy |
| `lib/state/errand_store.dart`, `personal_preferences.dart` | Requester defaults, saved mode restoration, role-specific review/count helpers |
| `lib/ui/role_dashboard.dart`, `marketplace.dart`, `app.dart` | Shared mode control, dashboard/navigation transitions, responsive live-post preview |
| `lib/ui/account.dart`, `errand_card.dart`, `details.dart` | Role-specific profile activity and requester reputation |
| `test/account_modes_test.dart`, `login_roles_test.dart`, `login_helpers.dart`, `public_entry_test.dart`, `registration_test.dart`, `responsive_login_test.dart`, `navigation_test.dart` | Registration/login, both mode transitions, identity/wallet/history preservation, restored mode and responsive checks |
| `test/account_modes_php_test.php` | Transactional MySQL checks of the existing server authorization rules |

## Validation

Validated on December 12, 2026: all 277 Flutter tests passed, Flutter analysis
reported no issues, the transactional MySQL mode/permission checks passed, and
the web release build succeeded. The served preview bundle was checked for the
new registration copy and dashboard control, with the old login role prompt absent.
Updated visual captures are available in `build/design-review/index.html`.

Run `flutter analyze --no-pub` and `flutter test --no-pub`. The widget flow posts an
errand, switches to Runner, accepts another user's eligible errand, then switches
back and checks both histories and the same balance/ledger. Responsive cases cover
320px, 375px and desktop widths, including 200% text.

With the existing MySQL service running, execute:

```powershell
C:\xampp\php\php.exe test\account_modes_php_test.php
```

This integration check creates isolated users/tasks inside a rolled-back database
transaction. It checks one identity posting and accepting, one wallet, an unchanged
ledger on acceptance, self-accept prevention, unverified actions, assigned-runner
authorization and separate support permissions.

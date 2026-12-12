# Post an errand

The Requester posting interface uses five steps: errand details, pickup and
delivery, schedule and instructions, budget, then review and secure payment.
It is a dedicated full-screen composer with a centered 480px maximum width, one
scroll area, a fixed Back/title/Save and exit header, a slim progress bar and
keyboard-aware primary action. The dashboard navigation is hidden until exit or
successful publication, which returns to Requester Home.

## Shared components and changed files

- `lib/ui/post_form.dart`: wizard state, step validation, draft lifecycle, map and
  route integration, edit-from-review navigation, funding checks and publication.
- `lib/ui/app.dart`: mounts the composer outside dashboard chrome and restores
  Home after saving or publishing.
- `lib/ui/onboarding_scaffold.dart`: optional title and header action extend the
  existing registration/verification layout. Existing callers retain their layout.
- `lib/ui/components.dart`: existing `field` gains optional permanent labels,
  expandable multiline inputs, inline map actions and custom keyboard scroll
  padding. Existing input defaults are retained.
- `lib/ui/wizard_widgets.dart`: reusable choice tiles, editable review sections
  and compact inline notices built from the existing `AppSurface` and tokens.
- Existing `Entrance`, `AsyncActionButton`, `PurchasePaymentChoices`, category
  icons, `MapPointPicker`, `ErrandMap` and wallet funding screens are reused.
- `lib/ui/presentation_sequence.dart`: preserves the upstream 70-second parcel
  demo using stable wizard anchors and validated transitions through all five
  steps. The demo opens My Errands after publication to continue tracking.
- `test/post_wizard_test.dart`, `post_helpers.dart` and existing posting, routing,
  account-mode, navigation, recovery and usability tests cover the updated flow.

No dependency, authentication, API, database schema or financial-rule changes
were needed.

## Preserved behavior

All supported categories, manual addresses, map search/pins, listing area, manual
distance, travel methods, relative/custom deadlines, urgency, special instructions,
Runner invitations, promo credits and payment methods remain available. Review
sections return to their corresponding step without clearing entered information.
Confirmation rechecks all required data, including expired restored deadlines.

Drafts retain their account-specific storage key, fields, pins, route geometry,
deadline and stable post ID. A `wizardVersion: 2` marker distinguishes five-step
positions. Old three-step draft positions map to steps 1, 4 and 5 respectively.
The restored notice appears only after restoration and can be dismissed.
Autosaves run without repetitive success banners. Save and exit waits for a
successful save; storage failures keep the edited composer open. Back from the
first step also saves before exit. An untouched empty form exits without creating
a blank draft. Discard requires confirmation and suppresses the dispose-time save.

Both pins and a supported road travel method trigger the existing OSRM request
automatically. Retry/recalculate remains available. Editing an address clears its
pin and derived road distance/time; late responses are ignored using a request
version. The route preview is expandable. Estimates label car-based travel time
and distinguish road estimates from user-entered distance.

Budget and review retain the current peso purchase budget separately from Runner
CY earnings, the existing service fee and eligible promo discount. Available,
required and remaining CY are shown. Insufficient funds disable confirmation and
link to the existing funding screen. No funds move or errand publishes before
confirmation. The existing stable post ID, server request journal and duplicate
checks remain in use. Pending submission disables controls, and failures keep the
draft with a visible inline error and retry action.

## Existing limitations

- Purchase-budget payments remain simulated; the interface states that no real
  money moves. This redesign does not connect a payment provider.
- Automatic OSRM estimates support Car and Motorcycle using car roads. Traffic,
  motorcycle restrictions and actual journey conditions may differ. Other travel
  methods use manual distance. No unsupported distance or ETA is invented.
- Manual-address posts remain discoverable under All locations. Nearby discovery
  requires a pickup pin.
- Drafts are stored per account on this device/browser and do not sync across
  devices. Clearing browser storage can remove them.

## Checks

The wizard tests exercise validation on each step, legacy migration, custom date
and time pickers, review edits, save/restore/discard, storage failures, insufficient
funds, delayed and failed submissions, duplicate protection, real map-picker UI
with deterministic service responses, automatic routing/retry/manual fallback,
and desktop/mobile layouts including keyboard insets and 200% text.
The pulled mobile checkout and interaction tests use the dedicated composer;
the live presentation tests cover playback, seeking, retries and final receipts.

`test/route_form_test.dart` also checks saved route precision and stale responses.
The unchanged transactional `test/purchase_currency_php_test.php` passed financial
settlement/refund and duplicate-protection checks. `test/map_live_check.php`
successfully exercised the configured live place search and OSRM route services.

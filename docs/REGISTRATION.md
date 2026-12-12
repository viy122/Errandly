# Registration

Registration opens a full-screen route from Welcome or Log in. Every account can
request and run errands; registration does not ask users to choose an account role.
Login is also role-neutral. New accounts start in Requester mode and can switch
to Runner from the dashboard after meeting the existing verification requirements.
Back moves to the previous step without
clearing input; leaving from the first step asks before discarding an edited draft.
Drafts, passwords and selected images remain in memory and do not survive reload.

The two steps are account details and profile setup with consent.
The existing `ErrandStore.register` API, server-generated account ID, password rules,
account verification gate and per-account device mode preference remain in use. Submissions are
disabled while saving, and server errors retain the draft for correction and retry.

## Existing backend limits

- Registration accepts a profile-photo boolean, not an image upload. The existing
  image picker provides real local previews, replacement and removal. No profile
  or identity image bytes are submitted or stored; the screen states this explicitly.
- Selecting an identity image satisfies the existing client-side attachment gate.
  It does not verify the account. Email, phone and identity verification remain
  the application's existing simulated process after registration.
- Consent is validated in the client as before. The registration API has no consent
  record or document storage fields. The separately opened terms and privacy text
  reorganize the existing in-app guidance.

## Verification

`flutter test test/registration_test.dart` covers Requester defaults regardless of
the previous mode, validation, password
visibility and confirmation, navigation and draft retention, discard confirmation,
consent links, local image actions and failures, API errors and duplicate submission
prevention, login-sheet dismissal, server identity, and responsive layouts including
safe areas, keyboard insets and 200% text. Existing login, widget and API-store tests
cover integration with the shared authentication components.

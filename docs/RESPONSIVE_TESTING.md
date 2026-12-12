# Responsive layout checks

The whole web app uses a centered viewport capped at 420 logical pixels,
including its Navigator and modal overlays. Narrower browsers use their full
width. A neutral outer background fills the remaining desktop space. Both
layout constraints and MediaQuery report the capped size, keeping splash,
login and signed-in screens in the phone layout with bottom navigation.
Login uses flexible 16-24px side padding. Safe-area and keyboard insets are
preserved, and existing screens scroll vertically inside the app viewport.

`test/responsive_login_test.dart` exercises each of these sizes at normal text
size and 200% text size:

| Viewport (logical pixels) | Coverage |
| --- | --- |
| 320 x 640 | Small phone |
| 375 x 812 | Large phone |
| 768 x 1024 | Tablet |
| 1440 x 900 | Desktop |
| 640 x 320 | Short landscape |
| 844 x 390 | Wide landscape |

Each case includes top/bottom and horizontal safe areas, then opens a simulated
keyboard (260px in portrait and desktop cases, 100px in short landscape). Checks
cover centered/max-width layout, equal role widths, unclipped text, controls
within horizontal bounds, touch targets at least 48px high, automatic scrolling
to the focused password field, scrolling to Log in above the keyboard, and
validation after submission.

`test/web_app_viewport_test.dart` checks the centered viewport, splash, login,
registration overlay and signed-in bottom navigation at browser widths of
320, 375, 768 and 1440px. Native app navigation tests remain independent.
Keyboard role selection, direct demo entry, authentication, registration and
password-reset regressions remain in the existing login suites.

`test/account_screens_test.dart` checks My Errands, Wallet and My Profile at
320 x 700, 375 x 812, 1440 x 900 and 640 x 320, with normal and 200% text.
It verifies fixed headers and navigation, reachable page footers, the 420px
viewport cap, no layout overflow, and one main vertical scroll view sharing
its controller with the scrollbar. It also covers live status counts, the status
picker, limited previews, lazy full histories, transaction receipts,
cash-out fees and limits, profile editing and privacy saves using test data.

`test/my_errands_filters_test.dart` verifies the full-width Status picker and
mobile bottom sheet at 320, 375 and 420px, at normal and 200% text size. It checks
complete Awaiting Confirmation labels, sage selection with a checkmark,
filtering for each status, live count updates in the open sheet, automatic
dismissal after selection, keyboard opening/dismissal, short-screen scrolling
and the compact Posted empty state.

`test/runner_screens_test.dart` covers Find Errands, My Errands, Messages,
Wallet and Profile at 320, 375, 420 and 1440px, plus short landscape, at normal
and 200% text size. It checks the single vertical scroll area and matching
scrollbar controller, fixed header/navigation, complete transaction amounts,
last-item clearance, one original mascot image, live job counts, prominent job
steps, combined filters, real unread indicators and existing destinations.
Nearby/GPS/map choice, location-denial, refresh, wallet eligibility and private
conversation rules remain covered by their existing regression suites.

```powershell
flutter test test/web_app_viewport_test.dart test/responsive_login_test.dart test/public_entry_test.dart
flutter test test/widget_test.dart test/login_roles_test.dart test/polish_flows_test.dart test/post_visibility_test.dart
flutter test test/account_screens_test.dart
flutter test test/my_errands_filters_test.dart
flutter test test/runner_screens_test.dart test/nearby_feed_test.dart test/location_choices_test.dart
flutter analyze
flutter build web --no-wasm-dry-run
```

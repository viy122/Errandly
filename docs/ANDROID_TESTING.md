# Android readiness

The app restores its API token and unresolved JSON mutation references from encrypted flutter_secure_storage on native platforms. Storage is scoped to the API endpoint. Sign-out and expired sessions clear both; Android cloud backup is disabled to prevent copying encrypted session data without its device key. Preferences/onboarding/drafts still use SharedPreferences and survive ordinary app updates. Uninstalling or clearing app data resets first-use onboarding. Keep the application ID and signing key unchanged for updates.

Logo intro runs on each cold launch. Background/resume keeps the current screen, pauses/resumes the intro video, stops foreground polling and refreshes on resume. Android Back returns from secondary tabs without closing the app. Fields resize with the keyboard. GPS requests foreground coarse/fine permissions only when requested; denied permissions keep manual location available. Proof selection uses the system file picker and does not request broad storage/camera access. Alerts are in-app only; closed-app push notifications are not configured.

## Build

Run tools/build-apk.ps1 -ApiUrl http://10.0.2.2/errandly/api/index.php for the standard Android emulator with local XAMPP. Real phones use the laptop LAN address on the same Wi-Fi, or an online HTTPS endpoint. 127.0.0.1 on a phone means that phone, not the development computer. Local HTTP is allowed only in debug/profile builds.

For release, copy android/key.properties.example to the ignored android/key.properties and configure your existing private keystore. Use tools/build-apk.ps1 -ApiUrl https://YOUR-HOST/api/index.php -Release. The release build refuses absent signing credentials instead of silently using a debug key. The script requires HTTPS for release. Preserve the key securely; do not commit keystores/passwords. Version is 1.0.3+4. A properly configured online backend is still required for remote-device use.

## Device acceptance checks

1. Install and launch: intro appears, complete all three guide pages; force-stop/reopen: intro repeats, guide does not.
2. Sign in, force-stop/reopen, verify same account; logout, reopen and verify signed out. Test expired session on normal commands and proof upload. Reinstall/clear data resets login and guide.
3. Background/resume in chat and a draft; no polling while backgrounded, refresh after resume, text and draft retained. No duplicate send/post when tapped twice or after an uncertain response.
4. Airplane mode during save: show connection/retry message, keep entered text/images, retry the same action safely. Backend cold starts may take up to a minute; no automatic mutation retries.
5. Deny GPS, disable GPS and deny permanently; manual search/pin selection must still work. Cancel image selection; previous selection remains. Test valid and oversized proof images.
6. At 320/393px, show the keyboard on login/post/chat; buttons remain reachable; Back dismisses the keyboard/dialog first and returns from secondary tabs to their parent.
7. Upgrade with the same signing key/application ID and a greater version code; verify account/preferences persist.
8. Use two actual devices for requester/runner flow: post, accept, chat, receipt/item proof, PIN, confirm, exact balances/refunds.

Automated tests cover startup/guide persistence, native session restart and retry journal persistence, logout/expiry, account isolation, lifecycle polling, responsive layouts and posting/chat validation. Actual Android device testing and cryptographic plugin behavior require a running device/emulator; passing unit tests alone does not verify those.

## Android plugin registration

A successful Gradle compile alone does not prove native plugins work. The APK must contain io.flutter.plugins.GeneratedPluginRegistrant. tools/build-apk.ps1 runs dependency generation explicitly and fails if it fails or the Java registrant is missing. The Android Gradle configuration also refuses to compile without the registrant. Do not ignore a failed flutter pub get and then ship an APK built with --no-pub.

For Android builds on Windows, the build script temporarily disables Flutter desktop tooling only for its child commands. This avoids unrelated desktop symlink requirements without changing Windows Developer Mode, global Flutter settings or the desktop source directories.

The native integration harness is integration_test/android_smoke_test.dart with test_driver/android_smoke_driver.dart. For a low-resource computer, first build the test APK with --target integration_test/android_smoke_test.dart --dart-define=INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=false, then boot the emulator and use flutter drive --no-pub --target integration_test/android_smoke_test.dart --driver test_driver/android_smoke_driver.dart --use-application-binary=PATH_TO_TEST_APK. Keep test APKs separate from the normal lib/main.dart build.

## Native validation: 2026-12-11

Two integration cases passed on the Android API 36 emulator with actual platform plugins: encrypted token/retry persistence and logout; native preferences remembering guide completion while the launch intro appears again for a fresh widget tree. These are isolated tests using HTTP mocks and separate storage keys, not a live requester/runner backend or physical-device acceptance test. The earlier 130 unit/widget tests passed; the native checks specifically caught and resolved missing Android plugin registration that those tests could not detect.

On an 8 GB host, build the test APK before starting the emulator and stop idle Gradle daemons. If streamed installation crashes the emulator's package service, install the test-only APK with adb install --no-streaming -r first; this separated installation succeeded during validation. Use the Android x64 target for emulator-only APKs. Build the normal app separately afterward; never distribute the integration-test binary as Errandly.

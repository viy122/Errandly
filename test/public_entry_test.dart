import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/mascot_splash.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/onboarding.dart';
import 'package:errandly/data/public_entry_location.dart';
import 'package:errandly/data/public_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

Widget launch({bool reduced = false, bool enabled = true}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: child!,
  ),
  home: PublicIntroGate(
    enabled: enabled,
    child: const Scaffold(body: Text('Login ready')),
  ),
);

void main() {
  testWidgets(
    'keyboard starts at email and submits the single login form from password',
    (tester) async {
      final store = ErrandStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: ListenableBuilder(
            listenable: store,
            builder: (context, _) => store.currentId == null
                ? PublicLogin(store: store)
                : const Scaffold(body: Text('Signed in')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Use demo accounts'), findsNothing);
      expect(find.text('Requester'), findsNothing);
      expect(find.text('Runner'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final email = find.byKey(const ValueKey('login-email'));
      final password = find.byKey(const ValueKey('login-password'));
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: email, matching: find.byType(EditableText)),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.enterText(email, 'anna@example.com');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: password,
                matching: find.byType(EditableText),
              ),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.enterText(password, 'demo123');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(store.currentId, 'anna');
      expect(store.runnerMode, isFalse);
      expect(find.text('Signed in'), findsOneWidget);
    },
  );

  for (final runner in [false, true]) {
    testWidgets('single demo action restores the saved mode runner=$runner', (
      tester,
    ) async {
      final store = ErrandStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: ListenableBuilder(
            listenable: store,
            builder: (context, _) => store.currentId == null
                ? PublicLogin(store: store)
                : const Scaffold(body: Text('Signed in')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Continue as Demo User'), findsOneWidget);
      expect(find.text('Use demo accounts'), findsNothing);
      await store.preferences.setRole('anna', runner).catchError((_) {});
      await tapVisible(tester, find.text('Continue as Demo User'));
      expect(store.currentId, 'anna');
      expect(store.runnerMode, runner);
      expect(find.text('Signed in'), findsOneWidget);
      expect(find.text('Enter a valid email'), findsNothing);
    });
  }

  testWidgets(
    'short phone viewport scrolls with keyboard and preserves destinations',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final store = ErrandStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(MaterialApp(home: PublicLogin(store: store)));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(Image).first).dy,
        lessThanOrEqualTo(24),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('login-email'))).dx,
        24,
      );
      await tapVisible(tester, find.text('Forgot password?'));
      expect(find.byType(ForgotPassword), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(ForgotPassword),
          matching: find.byType(TextFormField),
        ),
        'anna@example.com',
      );
      await tapVisible(tester, find.text('Simulate reset email'));
      await tapVisible(tester, find.text('Done'));
      await tapVisible(tester, find.text('Create an account'));
      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('registration-back')));
      expect(find.text('How Errandly works'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('entry predicate respects deployment paths, queries and deep links', () {
    final base = Uri.parse('https://example.test/errandly/');
    for (final path in ['', '?campaign=home', '#/', 'index.html']) {
      expect(publicEntryMatches(base.resolve(path), base, '/'), isTrue);
    }
    for (final path in ['#/wallet', '#/errands/42', 'wallet', 'profile']) {
      expect(publicEntryMatches(base.resolve(path), base, '/wallet'), isFalse);
    }
    expect(publicEntryMatches(base, base, '/wallet'), isFalse);
  });

  if (kIsWeb) {
    for (final signedIn in [false, true]) {
      testWidgets('real web app launch (signedIn=$signedIn)', (tester) async {
        final store = ErrandStore();
        addTearDown(store.dispose);
        if (signedIn) await store.demo('anna');
        await tester.pumpWidget(ErrandlyApp(store: store, showIntro: true));
        if (signedIn) {
          expect(find.byType(MascotSplash), findsNothing);
          expect(find.byType(Shell), findsOneWidget);
          await store.logout();
          await tester.pumpAndSettle();
        } else if (isPublicEntry()) {
          expect(find.byType(MascotSplash), findsOneWidget);
          await tester.pumpAndSettle();
        } else {
          // Flutter's browser runner has its own non-public /static URL.
          await tester.pumpAndSettle();
        }
        expect(find.byType(PublicLogin), findsOneWidget);
        expect(find.byType(OnboardingGuide), findsNothing);
        expect(find.byType(MascotSplash), findsNothing);
        expect(find.text('Watch the Errandly intro'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets(
    'two second splash automatically finishes and never repeats on rebuild',
    (tester) async {
      await tester.pumpWidget(launch());
      await tester.runAsync(() async {
        await precacheImage(
          const AssetImage(mascotAsset),
          tester.element(find.byType(MascotSplash)),
        );
      });
      await tester.pump();
      expect(find.byType(MascotSplash), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.text('Login ready'), findsNothing);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Login ready'), findsOneWidget);
      await tester.pumpWidget(launch());
      expect(find.byType(MascotSplash), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(launch());
      expect(find.byType(MascotSplash), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final reduced in [true, false]) {
    testWidgets('bypass is permanent (reduced=$reduced)', (tester) async {
      await tester.pumpWidget(launch(reduced: reduced, enabled: reduced));
      expect(find.text('Login ready'), findsOneWidget);
      expect(find.byType(MascotSplash), findsNothing);
      await tester.pumpWidget(launch());
      expect(find.byType(MascotSplash), findsNothing);
    });
  }

  for (final width in [320.0, 1440.0]) {
    testWidgets(
      'public login validates, authenticates and keeps mobile width at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore();
        addTearDown(store.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: ListenableBuilder(
              listenable: store,
              builder: (context, _) => store.currentId == null
                  ? PublicLogin(store: store)
                  : const Scaffold(body: Text('Signed in')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final size = tester.getSize(
          find.byKey(const ValueKey('public-login-width')),
        );
        expect(size.width, lessThanOrEqualTo(420));
        expect(find.text('Watch the Errandly intro'), findsNothing);
        expect(find.text('Close login'), findsNothing);
        final theme = Theme.of(tester.element(find.byType(Form)));
        expect(theme.textTheme.bodyMedium!.fontFamily, 'Poppins');
        expect(theme.colorScheme.primary, const Color(0xFF2D5A49));
        expect(theme.colorScheme.onSurface, const Color(0xFF18362C));
        expect(theme.scaffoldBackgroundColor, splashBackground);
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
        expect(find.text('Enter a valid email'), findsOneWidget);
        expect(store.currentId, isNull);
        await tester.enterText(
          find.byKey(const ValueKey('login-email')),
          'anna@example.com',
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'incorrect',
        );
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
        expect(store.currentId, isNull);
        expect(find.byType(AuthForm), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'demo123',
        );
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
        expect(store.currentId, 'anna');
        expect(store.runnerMode, isFalse);
        expect(find.text('Signed in'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test(
    'Poppins applies to buttons, labels and errors as well as body text',
    () {
      final theme = loginTheme();
      expect(
        theme.filledButtonTheme.style!.textStyle!.resolve({})!.fontFamily,
        'Poppins',
      );
      expect(
        theme.textButtonTheme.style!.textStyle!.resolve({})!.fontFamily,
        'Poppins',
      );
      expect(theme.textTheme.bodySmall!.fontFamily, 'Poppins');
    },
  );
}

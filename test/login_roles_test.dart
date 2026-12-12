import 'package:errandly/state/errand_store.dart';
import 'package:errandly/state/personal_preferences.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/role_dashboard.dart';
import 'package:errandly/ui/marketplace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

class LoginStorage implements PreferenceStorage {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String value) async => data = value;
}

void main() {
  for (final width in [340.0, 1440.0]) {
    testWidgets(
      'one login and live dashboard modes preserve identity at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore(
          preferences: PersonalPreferences(storage: LoginStorage()),
        );
        addTearDown(store.dispose);
        await store.initialize();
        await tester.pumpWidget(ErrandlyApp(store: store));
        await tester.pumpAndSettle();
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Log in').last,
        );
        expect(find.byKey(const ValueKey('login-role')), findsNothing);
        expect(find.text('Requester'), findsNothing);
        expect(find.text('Runner'), findsNothing);
        await tapVisible(tester, find.text('Continue as Demo User').last);
        expect(store.currentId, 'anna');
        expect(store.runnerMode, isFalse);
        final user = store.user, wallet = store.wallet;
        expect(find.byType(RoleModeSwitch), findsOneWidget);
        await tapVisible(tester, find.byKey(const ValueKey('mode-runner')));
        expect(store.runnerMode, isTrue);
        expect(find.byType(Marketplace), findsOneWidget);
        expect(identical(store.user, user), isTrue);
        expect(identical(store.wallet, wallet), isTrue);
        await tapVisible(tester, find.byKey(const ValueKey('mode-requester')));
        expect(find.byType(RequesterDashboard), findsOneWidget);
        expect(store.currentId, 'anna');
        await tapVisible(tester, find.byKey(const ValueKey('mode-runner')));
        await tapVisible(tester, find.byKey(const ValueKey('nav-4')));
        await tapVisible(tester, find.text('Log out'));
        expect(store.currentId, isNull);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Log in').last,
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-email')),
          'anna@example.com',
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'demo123',
        );
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Log in').last,
        );
        expect(store.currentId, 'anna');
        expect(store.runnerMode, isTrue);
        expect(find.byType(Marketplace), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('invalid credentials keep the single login form signed out', (
    tester,
  ) async {
    final store = ErrandStore(
      preferences: PersonalPreferences(storage: LoginStorage()),
    );
    addTearDown(store.dispose);
    await store.initialize();
    await tester.pumpWidget(ErrandlyApp(store: store));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in').last);
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'anna@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'wrong-password',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in').last);
    expect(store.currentId, isNull);
    expect(find.byType(AuthForm), findsOneWidget);
    expect(find.byType(RoleModeSwitch), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'demo123',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in').last);
    expect(store.currentId, 'anna');
    expect(store.runnerMode, isFalse);
    expect(find.byType(RequesterDashboard), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

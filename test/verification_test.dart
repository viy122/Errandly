import 'dart:async';
import 'dart:convert';

import 'package:errandly/data/errand_api.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/design_tokens.dart';
import 'package:errandly/ui/marketplace.dart';
import 'package:errandly/ui/role_dashboard.dart';
import 'package:errandly/ui/onboarding_scaffold.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'api_store_test.dart' show stateFor, response;
import 'login_helpers.dart';

ErrandStore unverified({bool runner = false}) {
  final store = ErrandStore()..demo(runner ? 'ben' : 'anna');
  store.user.verified = false;
  store.user.idVerified = store.user.emailVerified = store.user.phoneVerified =
      false;
  return store;
}

Widget verificationApp(ErrandStore store, {double scale = 1}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: WebAppViewport(child: child!),
  ),
  home: ListenableBuilder(
    listenable: store,
    builder: (_, _) => store.currentId == null
        ? const Scaffold(body: Text('Signed out'))
        : store.user.verified
        ? Shell(store: store)
        : Verification(store: store),
  ),
);

Future<void> completeSteps(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tapVisible(tester, find.byKey(ValueKey('verification-step-$i')));
  }
}

void main() {
  for (final runner in [false, true]) {
    testWidgets(
      'verification is standalone, tracks actual checks and returns to ${runner ? 'Runner' : 'Requester'} dashboard',
      (tester) async {
        final store = unverified(runner: runner);
        addTearDown(store.dispose);
        await tester.pumpWidget(ErrandlyApp(store: store));
        await tester.pumpAndSettle();
        expect(find.byType(Verification), findsOneWidget);
        expect(find.byType(Shell), findsNothing);
        expect(find.byType(ErrandlyBottomNavigation), findsNothing);
        expect(find.byTooltip('Messages'), findsNothing);
        expect(find.byTooltip('Notifications'), findsNothing);
        expect(find.text('Wallet balance'), findsNothing);
        expect(find.text('0 of 3 completed'), findsOneWidget);
        expect(find.text(store.user.email), findsOneWidget);
        expect(find.text(store.user.phone), findsOneWidget);
        expect(
          find.textContaining('Verification is simulated'),
          findsOneWidget,
        );
        final finish = find.widgetWithText(
          FilledButton,
          'Complete verification',
        );
        expect(tester.widget<FilledButton>(finish).onPressed, isNull);
        for (var i = 0; i < 3; i++) {
          await tapVisible(
            tester,
            find.byKey(ValueKey('verification-step-$i')),
          );
          expect(find.byKey(ValueKey('verification-step-$i')), findsNothing);
          expect(find.text('${i + 1} of 3 completed'), findsOneWidget);
          expect(
            tester
                .widget<LinearProgressIndicator>(
                  find.byKey(const ValueKey('verification-progress')),
                )
                .value,
            (i + 1) / 3,
          );
          expect(store.user.verified, isFalse);
        }
        expect(tester.widget<FilledButton>(finish).onPressed, isNotNull);
        await tapVisible(tester, finish);
        expect(store.user.verified, isTrue);
        expect(store.runnerMode, runner);
        expect(find.byType(Verification), findsNothing);
        expect(
          runner ? find.byType(Marketplace) : find.byType(RequesterDashboard),
          findsOneWidget,
        );
        expect(find.byType(ErrandlyBottomNavigation), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'partial persisted statuses drive progress; demo settings and back preserve account permissions',
    (tester) async {
      final store = unverified();
      addTearDown(store.dispose);
      store.user.emailVerified = true;
      await tester.pumpWidget(verificationApp(store));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 completed'), findsOneWidget);
      expect(find.byKey(const ValueKey('verification-step-1')), findsNothing);
      expect(find.text('Demo settings'), findsOneWidget);
      final locations = find.widgetWithText(
        SwitchListTile,
        'Use sample locations',
      );
      await tapVisible(tester, locations);
      expect(store.user.locationAllowed, isTrue);
      expect(store.user.verified, isFalse);
      await tapVisible(tester, find.byKey(const ValueKey('verification-back')));
      expect(store.currentId, isNull);
      expect(find.text('Signed out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'API completion shows loading, prevents duplicate submission and recovers from rejection',
    (tester) async {
      final pending = Completer<http.Response>();
      var requests = 0;
      final store = ErrandStore.mysql(
        ErrandApi(
          url: 'http://localhost/verification-test',
          client: MockClient((request) async {
            final command = jsonDecode(request.body) as Map<String, dynamic>;
            final state = stateFor('anna');
            state['users'][0]['verified'] = false;
            if (command['action'] == 'verify') {
              requests++;
              expect(command['profile']['idVerified'], isTrue);
              expect(command['profile']['emailVerified'], isTrue);
              expect(command['profile']['phoneVerified'], isTrue);
              if (requests == 1) return pending.future;
              state['users'][0]['verified'] = true;
            }
            return response({'token': 'd' * 64, 'state': state});
          }),
        ),
      );
      addTearDown(store.dispose);
      await store.demo('anna');
      await tester.pumpWidget(verificationApp(store));
      await tester.pumpAndSettle();
      await completeSteps(tester);
      await tester.tap(find.text('Complete verification'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(requests, 1);
      expect(find.text('In progress'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Saving…'))
            .onPressed,
        isNull,
      );
      pending.complete(
        response({'error': 'Verification is temporarily unavailable.'}, 503),
      );
      await tester.pumpAndSettle();
      expect(store.user.verified, isFalse);
      expect(find.text('Failed'), findsOneWidget);
      expect(
        find.text('Verification is temporarily unavailable.'),
        findsOneWidget,
      );
      expect(find.byType(ErrandlyBottomNavigation), findsNothing);
      await tapVisible(tester, find.text('Complete verification'));
      expect(requests, 2);
      expect(store.user.verified, isTrue);
      expect(find.byType(Shell), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'disabled server demo mode never offers a working real-verification flow',
    (tester) async {
      final actions = <String>[];
      final store = ErrandStore.mysql(
        ErrandApi(
          url: 'http://localhost/verification-disabled-test',
          client: MockClient((request) async {
            final command = jsonDecode(request.body) as Map<String, dynamic>;
            actions.add(command['action']);
            final state = stateFor('anna');
            state['demo'] = false;
            state['users'][0]['verified'] = false;
            return response({'token': 'e' * 64, 'state': state});
          }),
        ),
      );
      addTearDown(store.dispose);
      await store.demo('anna');
      await tester.pumpWidget(verificationApp(store));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('no live verification service'),
        findsOneWidget,
      );
      expect(find.text('Demo settings'), findsNothing);
      for (var i = 0; i < 3; i++) {
        expect(
          tester
              .widget<TextButton>(find.byKey(ValueKey('verification-step-$i')))
              .onPressed,
          isNull,
        );
      }
      expect(actions, ['demo']);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Complete verification'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 640),
    const Size(375, 812),
    const Size(640, 320),
    const Size(1440, 900),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'verification fits $size with ${scale}x text, safe areas and one scroll view',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
          tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.view.resetViewPadding);
          final store = unverified();
          addTearDown(store.dispose);
          await tester.pumpWidget(verificationApp(store, scale: scale));
          await tester.pumpAndSettle();
          expect(find.byType(OnboardingScaffold), findsOneWidget);
          expect(find.byType(SingleChildScrollView), findsOneWidget);
          expect(find.byType(ErrandlyBottomNavigation), findsNothing);
          await completeSteps(tester);
          final primary = find.widgetWithText(
            FilledButton,
            'Complete verification',
          );
          expect(
            tester.getSize(primary).height,
            greaterThanOrEqualTo(AppSize.touchTarget),
          );
          expect(
            tester.getBottomRight(primary).dy,
            lessThanOrEqualTo(size.height - 16),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  test(
    'all theme entry points resolve to the same existing visual identity',
    () {
      for (final theme in [
        errandlyTheme(),
        loginTheme(),
        requesterHomeTheme(),
        errandlyPageTheme(),
      ]) {
        expect(theme.colorScheme.primary, AppColors.primary);
        expect(theme.scaffoldBackgroundColor, AppColors.background);
        expect(theme.textTheme.bodyMedium!.fontFamily, AppText.font);
        expect(
          theme.filledButtonTheme.style!.minimumSize!.resolve({})!.height,
          AppSize.touchTarget,
        );
      }
    },
  );
}

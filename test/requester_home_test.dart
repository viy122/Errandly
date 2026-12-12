import 'dart:math' as math;

import 'package:errandly/models/entities.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/mascot_splash.dart';
import 'package:errandly/ui/marketplace.dart';
import 'package:errandly/ui/post_form.dart';
import 'package:errandly/ui/requester_home.dart';
import 'package:errandly/ui/role_dashboard.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

Errand longRequest() =>
    Errand(
        id: 'home-long-title',
        ownerId: 'anna',
        title: 'Queue at the government service center and collect the requested documents',
        category: 'Queueing',
        description: 'Please collect the requested documents.',
        pickup: 'Service center, Nasugbu town proper',
        destination: 'CEA Building, Room 204, Nasugbu, Batangas',
        budget: 80,
        fee: 40,
        distance: 1000,
        deadline: DateTime.now().add(const Duration(days: 1)),
      )
      ..status = ErrandStatus.ongoing
      ..runnerId = 'ben'
      ..progress = 2;

Widget home(ErrandStore store, {double scale = 1}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: WebAppViewport(child: child!),
  ),
  home: ListenableBuilder(
    listenable: store,
    builder: (context, _) => Shell(store: store),
  ),
);

void main() {
  testWidgets('verification uses standalone onboarding and the shared theme', (
    tester,
  ) async {
    final store = ErrandStore()..demo('anna');
    addTearDown(store.dispose);
    store.user.verified = false;
    await tester.pumpWidget(home(store));
    await tester.pumpAndSettle();
    expect(find.byType(Verification), findsOneWidget);
    expect(find.byType(RequesterHomeHeader), findsNothing);
    expect(find.byType(ErrandlyBottomNavigation), findsNothing);
    expect(
      Theme.of(tester.element(find.byType(Verification)))
          .textTheme
          .bodyMedium!
          .fontFamily,
      'Poppins',
    );
    await tester.pumpWidget(const SizedBox());
  });
  for (final width in [320.0, 375.0, 768.0, 1440.0]) {
    testWidgets(
      'compact Requester Home uses live data and clears navigation at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore()..demo('anna');
        addTearDown(store.dispose);
        final request = longRequest();
        store.errands.add(request);
        await tester.pumpWidget(home(store));
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(Shell)).width, math.min(width, 420));
        expect(
          Theme.of(tester.element(find.byType(RequesterDashboard)))
              .textTheme
              .bodyMedium!
              .fontFamily,
          'Poppins',
        );
        expect(find.text('Wallet balance'), findsOneWidget);
        expect(find.text('Hi, Anna'), findsOneWidget);
        expect(find.text(store.user.location), findsOneWidget);
        expect(find.text('Need a hand?'), findsNothing);
        expect(find.byType(DashboardStats), findsNothing);
        expect(find.text('Your request wallet'), findsNothing);
        expect(find.text('Deadline'), findsNothing);
        expect(find.text('Purchase budget'), findsNothing);
        final homeHighlight = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byKey(const ValueKey('nav-0')),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect((homeHighlight.decoration as BoxDecoration).color, homeSage);
        final logo = tester.widget<Image>(find.byType(Image).first);
        expect((logo.image as AssetImage).assetName, mascotAsset);
        expect(logo.width, logo.height);
        final card = find.byKey(ValueKey('home-request-${request.id}'));
        expect(
          find.descendant(of: card, matching: find.text(request.title)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.text('Runner: Ben Santos')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: card,
            matching: find.text('${money(request.total)} CY secured'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.text(request.pickup)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.text(request.destination)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.text(progressLabels[2])),
          findsOneWidget,
        );
        final balance = store.wallet.available;
        store.wallet.available += 123;
        request.progress = 3;
        store.refresh();
        await tester.pumpAndSettle();
        expect(find.text('${money(balance + 123)} CY'), findsOneWidget);
        expect(
          find.descendant(of: card, matching: find.text(progressLabels[3])),
          findsOneWidget,
        );
        final last = find.byType(RequesterHomeCard).last;
        final track = find.descendant(
          of: last,
          matching: find.widgetWithText(OutlinedButton, 'Track request'),
        );
        await tester.ensureVisible(track);
        await tester.pumpAndSettle();
        final navTop = tester
            .getTopLeft(find.byType(ErrandlyBottomNavigation))
            .dy;
        expect(tester.getBottomRight(track).dy, lessThan(navTop));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final scenario in [
    (const Size(320, 640), 2.0),
    (const Size(640, 320), 1.0),
  ]) {
    testWidgets(
      'Home wraps and scrolls at ${scenario.$1}, text ${scenario.$2}x',
      (tester) async {
        tester.view.physicalSize = scenario.$1;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore()..demo('anna');
        addTearDown(store.dispose);
        store.errands.add(longRequest());
        await tester.pumpWidget(home(store, scale: scenario.$2));
        await tester.pumpAndSettle();
        final track = find.widgetWithText(OutlinedButton, 'Track request').last;
        await tester.ensureVisible(track);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomRight(track).dy,
          lessThan(tester.getTopLeft(find.byType(ErrandlyBottomNavigation)).dy),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'Home actions reach existing destinations and keep detail breakdowns',
    (tester) async {
      tester.view.physicalSize = const Size(375, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = ErrandStore()..demo('anna');
      addTearDown(store.dispose);
      final request = longRequest();
      store.errands.add(request);
      await tester.pumpWidget(home(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('home-wallet')));
      expect(find.byType(WalletPage), findsOneWidget);
      expect(find.text('Secured payments'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(WalletPage)))
            .textTheme
            .bodyMedium!
            .fontFamily,
        'Poppins',
      );
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      expect(find.byKey(const ValueKey('home-post')), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('nav-2')));
      expect(find.byType(PostForm), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      await tapVisible(tester, find.text('View all'));
      expect(find.byType(MyErrands), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      await tapVisible(tester, find.byTooltip('Messages'));
      expect(find.byType(MessagesPage), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      await tapVisible(tester, find.byTooltip('Notifications'));
      expect(find.byType(NotificationsPage), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Close notifications'));
      final card = find.byKey(ValueKey('home-request-${request.id}'));
      await tapVisible(
        tester,
        find.descendant(
          of: card,
          matching: find.widgetWithText(OutlinedButton, 'Track request'),
        ),
      );
      expect(find.byType(TaskDetails), findsOneWidget);
      expect(find.text('Deadline'), findsOneWidget);
      expect(find.text('Purchase budget'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

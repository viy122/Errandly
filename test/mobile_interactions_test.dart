import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/notification_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final runner in [false, true]) {
    testWidgets('rapid tab presses stay inside navigation, runner=$runner', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      final store = ErrandStore()..demo(runner ? 'ben' : 'anna');
      addTearDown(store.dispose);
      await tester.pumpWidget(ErrandlyApp(store: store));
      await tester.pumpAndSettle();
      final bar = find.byType(ErrandlyBottomNavigation);
      final bounds = tester.getRect(bar);
      expect(find.text('Post an errand'), findsNothing);
      for (final i in [1, 3, 4, 1, runner ? 5 : 2, 0, 3, 0]) {
        final target = find.byKey(ValueKey('nav-$i'));
        final gesture = await tester.startGesture(tester.getCenter(target));
        await tester.pump(const Duration(milliseconds: 35));
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 45));
        if (i == 2) {
          expect(find.byType(ErrandlyBottomNavigation), findsNothing);
          await tester.tap(find.text('Save and exit'));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('dashboard-mode-switch')),
            findsOneWidget,
          );
          continue;
        }
        expect(
          find.byKey(ValueKey((store.currentId, runner, i))),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('dashboard-mode-switch')),
          i == 0 ? findsOneWidget : findsNothing,
        );
        expect(tester.getRect(bar), bounds);
        final surface = tester.getRect(
          find.byKey(const ValueKey('navigation-bar-surface')),
        );
        final indicator = tester.getRect(find.byKey(ValueKey('nav-icon-$i')));
        expect(
          indicator.left,
          greaterThanOrEqualTo(tester.getRect(target).left),
        );
        expect(
          indicator.right,
          lessThanOrEqualTo(tester.getRect(target).right),
        );
        if (i != 2) expect(indicator.top, greaterThanOrEqualTo(surface.top));
        expect(indicator.bottom, lessThan(surface.bottom - 24));
      }
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dashboard-mode-switch')),
        findsOneWidget,
      );
      for (final mode in [!runner, runner]) {
        await tester.tap(
          find.byKey(ValueKey(mode ? 'mode-runner' : 'mode-requester')),
        );
        await tester.pumpAndSettle();
        expect(store.runnerMode, mode);
        expect(
          find.byKey(const ValueKey('nav-icon-2')),
          mode ? findsNothing : findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('nav-icon-5')),
          mode ? findsOneWidget : findsNothing,
        );
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'notification preferences reuse one sheet and preserve the filter',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = ErrandStore()..demo('anna');
      addTearDown(store.dispose);
      await tester.pumpWidget(ErrandlyApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      final wallet = find.widgetWithText(ChoiceChip, 'Wallet');
      await tester.tap(wallet);
      await tester.pumpAndSettle();
      final size = tester.getSize(find.byType(NotificationsSheet));
      await tester.tap(find.byTooltip('Notification settings'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationSettings), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(tester.getSize(find.byType(NotificationsSheet)), size);
      await tester.tap(find.byTooltip('Close settings'));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(wallet).selected, isTrue);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close notifications'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('chat composer remains above the keyboard on a short screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final store = ErrandStore()..demo('ben');
    addTearDown(store.dispose);
    final job = store.errands.first;
    store.accept(job);
    await tester.pumpWidget(ErrandlyApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-5')));
    await tester.pumpAndSettle();
    final thread = find.byKey(ValueKey('inbox-${job.id}-${job.ownerId}'));
    await tester.ensureVisible(thread);
    await tester.tap(thread);
    await tester.pumpAndSettle();
    final composer = find.descendant(
      of: find.byType(ChatPanel),
      matching: find.byType(TextField),
    );
    await tester.enterText(
      composer,
      'Please confirm the pickup address and time.',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 275);
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(composer).dy, lessThanOrEqualTo(325));
    expect(
      tester.getBottomRight(find.byTooltip('Send message')).dy,
      lessThanOrEqualTo(325),
    );
    await tester.pumpWidget(const SizedBox());
  });
}

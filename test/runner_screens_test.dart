import 'dart:math' as math;

import 'package:errandly/models/entities.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/errand_card.dart';
import 'package:errandly/ui/mascot_splash.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

Errand runnerErrand(
  String id, {
  ErrandStatus status = ErrandStatus.posted,
  int progress = 0,
}) =>
    Errand(
        id: id,
        ownerId: 'anna',
        title:
            'Collect the requested documents from the government service center $id',
        category: 'Delivery',
        description: 'Please bring the parcel to the library.',
        pickup: 'Campus store, Nasugbu town proper',
        destination: 'Library, second floor reception',
        budget: 500,
        fee: 125,
        distance: 1500,
        deadline: DateTime.now().add(const Duration(days: 1)),
      )
      ..status = status
      ..progress = progress
      ..runnerId = status == ErrandStatus.posted ? null : 'ben';

ErrandStore runnerFixture() {
  final store = ErrandStore()..demo('ben');
  store.errands.clear();
  store.messages.clear();
  store.notifications.clear();
  store.transactions.clear();
  store.reviews.clear();
  store.errands.addAll([
    runnerErrand('pickup', status: ErrandStatus.ongoing, progress: 2),
    runnerErrand('arrived', status: ErrandStatus.ongoing, progress: 5),
    runnerErrand('done', status: ErrandStatus.completed, progress: 7),
    for (var i = 0; i < 6; i++) runnerErrand('opportunity-$i'),
  ]);
  store.wallet.available = 1234567.89;
  store.wallet.withdrawable = 500;
  for (var i = 0; i < 6; i++) {
    store.entry(
      'ben',
      i.isEven ? 'Runner Earnings' : 'Purchase Reimbursement',
      1234567.89 + i,
      'Reference $i',
      currency: i.isEven ? 'CY' : 'PHP',
    );
  }
  store.messages.add(
    ChatMessage(
      'pickup',
      'anna',
      'Your parcel is ready at the front desk.',
      recipientId: 'ben',
    ),
  );
  store.notice(
    'ben',
    'Messages',
    'Anna: Your parcel is ready at the front desk.',
    'pickup',
  );
  store.reviews.add(
    Review('done', 'anna', 'ben', 5, 'Thank you for your help.', {
      'Communication': 5,
    }),
  );
  return store;
}

Widget runnerApp(ErrandStore store, {double scale = 1}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: WebAppViewport(child: child!),
  ),
  home: ListenableBuilder(
    listenable: store,
    builder: (_, _) => Shell(store: store),
  ),
);

void main() {
  for (final size in [
    const Size(320, 800),
    const Size(375, 812),
    const Size(420, 900),
    const Size(1440, 900),
    const Size(640, 320),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Runner screens fit $size at ${scale}x text and scroll above navigation',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = runnerFixture();
          addTearDown(store.dispose);
          await tester.pumpWidget(runnerApp(store, scale: scale));
          await tester.pumpAndSettle();
          for (final page in [0, 1, 5, 3, 4]) {
            await tapVisible(tester, find.byKey(ValueKey('nav-$page')));
            final shell = find.byType(Shell);
            expect(tester.getSize(shell).width, math.min(size.width, 420));
            final scrollFinder = find.descendant(
              of: shell,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is SingleChildScrollView &&
                    widget.scrollDirection == Axis.vertical,
              ),
            );
            expect(scrollFinder, findsOneWidget);
            final view = tester.widget<SingleChildScrollView>(scrollFinder);
            final bar = tester.widget<Scrollbar>(
              find
                  .descendant(of: shell, matching: find.byType(Scrollbar))
                  .first,
            );
            expect(identical(view.controller, bar.controller), isTrue);
            final header = find.byKey(
              ValueKey(
                page == 0 ? 'runner-find-header' : 'section-page-header',
              ),
            );
            final headerTop = tester.getTopLeft(header).dy;
            final navTop = tester
                .getTopLeft(find.byType(ErrandlyBottomNavigation))
                .dy;
            if (page == 0) {
              expect(find.text('Active jobs (2)'), findsOneWidget);
              expect(
                find.byWidgetPredicate(
                  (w) =>
                      w is Image &&
                      w.image is AssetImage &&
                      (w.image as AssetImage).assetName == mascotAsset,
                ),
                findsOneWidget,
              );
              expect(find.text('Available errands'), findsNothing);
              final search = tester.getRect(
                find.byKey(const ValueKey('feed-search')),
              );
              expect(search.width, math.min(size.width, 420) - 32);
            }
            expect(
              Theme.of(
                tester.element(
                  page == 0 ? find.byType(ErrandCard).first : scrollFinder,
                ),
              ).textTheme.bodyMedium!.fontFamily,
              'Poppins',
            );
            view.controller!.jumpTo(view.controller!.position.maxScrollExtent);
            await tester.pumpAndSettle();
            final last = switch (page) {
              0 => find.byTooltip('Message requester').last,
              1 => find.widgetWithText(OutlinedButton, 'Continue job').last,
              5 => find.byKey(const ValueKey('inbox-done-anna')),
              3 => find.byType(WalletEntryCard).last,
              _ => find.text('Log out'),
            };
            expect(tester.getRect(last).bottom, lessThanOrEqualTo(navTop));
            expect(tester.getTopLeft(header).dy, headerTop);
            expect(
              tester.getTopLeft(find.byType(ErrandlyBottomNavigation)).dy,
              navTop,
            );
            if (page == 3) {
              final earnings = find.byKey(
                const ValueKey('wallet-value-Total earnings'),
              );
              final breakdown = find
                  .ancestor(of: earnings, matching: find.byType(Material))
                  .first;
              expect(
                tester.getRect(earnings).right,
                closeTo(tester.getRect(breakdown).right - 16, .1),
              );
              for (final card in find.byType(WalletEntryCard).evaluate()) {
                for (final paragraph
                    in find
                        .descendant(
                          of: find.byWidget(card.widget),
                          matching: find.byType(RichText),
                        )
                        .evaluate()) {
                  expect(
                    (paragraph.renderObject! as RenderParagraph)
                        .didExceedMaxLines,
                    isFalse,
                  );
                }
              }
            }
            expect(tester.takeException(), isNull, reason: 'page $page');
          }
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets(
    'active jobs, progress actions, wallet, messages and profile remain connected',
    (tester) async {
      final store = runnerFixture();
      addTearDown(store.dispose);
      await tester.pumpWidget(runnerApp(store));
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.byKey(const ValueKey('runner-active-jobs')),
      );
      expect(find.text('Active Jobs (2)'), findsOneWidget);
      expect(find.text('At pickup'), findsOneWidget);
      expect(find.text('Arrived'), findsOneWidget);
      final step = tester.widget<Text>(
        find.byKey(const ValueKey('job-step-pickup')),
      );
      expect(step.style!.fontSize, 16);
      expect(step.style!.fontWeight, FontWeight.w600);
      await tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Continue job').first,
      );
      expect(find.byType(TaskDetails), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Close details'));
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      await tapVisible(tester, find.byKey(const ValueKey('runner-wallet')));
      expect(find.byType(WalletPage), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Cash out'));
      expect(find.byType(WalletAction), findsOneWidget);
      expect(find.text('Minimum cash out'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Cancel'));
      await tapVisible(tester, find.text('All activity'));
      expect(find.byType(WalletHistoryPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('nav-5')));
      final badge = find.byKey(const ValueKey('thread-unread-pickup-anna'));
      expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
      store.notifications.single.read = true;
      store.refresh();
      await tester.pumpAndSettle();
      expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);
      await tapVisible(tester, find.byKey(const ValueKey('inbox-pickup-anna')));
      expect(find.byType(ChatPanel), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Close chat'));
      await tapVisible(tester, find.byKey(const ValueKey('nav-4')));
      final tabs = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .toList();
      expect(tabs.map((chip) => (chip.label as Text).data), [
        'Completed',
        'Reviews',
        'Posts',
      ]);
      expect(tabs.first.selected, isTrue);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsNothing);
      await tapVisible(tester, find.text('Edit profile'));
      expect(find.byType(EditProfile), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('combined filters count, search clear and genuine empty states', (
    tester,
  ) async {
    final store = runnerFixture();
    addTearDown(store.dispose);
    await tester.pumpWidget(runnerApp(store));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const ValueKey('feed-filters')));
    expect(find.byType(BottomSheet), findsOneWidget);
    await tapVisible(tester, find.byType(DropdownButtonFormField<String>));
    await tapVisible(tester, find.text('Printing').last);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('feed-sort-Highest Pay')),
    );
    await tapVisible(tester, find.byKey(const ValueKey('apply-feed-filters')));
    expect(find.text('Filters (2)'), findsOneWidget);
    expect(find.text('No matching errands'), findsOneWidget);
    await tapVisible(tester, find.text('Clear filters'));
    expect(find.text('Filters'), findsOneWidget);
    expect(find.byType(ErrandCard), findsNWidgets(6));
    await tester.enterText(
      find.byKey(const ValueKey('feed-search')),
      'missing parcel',
    );
    await tester.pumpAndSettle();
    expect(find.text('No matching errands'), findsOneWidget);
    await tapVisible(tester, find.text('Clear filters'));
    for (final errand in store.errands.where((e) => e.available)) {
      errand.status = ErrandStatus.cancelled;
    }
    store.refresh();
    await tester.pumpAndSettle();
    expect(find.text('No errands available right now.'), findsOneWidget);
    expect(find.text('No matching errands'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

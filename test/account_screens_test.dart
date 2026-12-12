import 'dart:math' as math;

import 'package:errandly/models/entities.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/transaction_receipt.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

ErrandStore fixture() {
  final s = ErrandStore()..demo('anna');
  s.errands.clear();
  s.transactions.clear();
  s.reviews.clear();
  for (var i = 0; i < 16; i++) {
    s.errands.add(
      Errand(
        id: 'account-$i',
        ownerId: 'anna',
        title:
            'Collect the requested documents from the government service center $i',
        category: 'Queueing',
        description: 'Please collect the documents.',
        pickup: 'Service center',
        destination: 'Nasugbu, Batangas',
        budget: 10,
        fee: 25,
        distance: 1000,
        deadline: DateTime.now().add(const Duration(days: 2)),
      )..status = i < 8 ? ErrandStatus.posted : ErrandStatus.completed,
    );
    s.entry('anna', 'Top Up', 100 + i.toDouble(), 'Transaction reference $i');
  }
  for (var i = 0; i < 7; i++) {
    s.reviews.add(
      Review('account-$i', 'ben', 'anna', 5, 'Review $i', {'Communication': 5}),
    );
  }
  return s;
}

Widget app(ErrandStore store, {double scale = 1}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: WebAppViewport(child: child!),
  ),
  home: ListenableBuilder(
    listenable: store,
    builder: (_, _) => store.currentId == null
        ? const Scaffold(body: Text('Signed out'))
        : Shell(store: store),
  ),
);

void main() {
  testWidgets(
    'cash out confirmation shows fees and limits and records the transfer',
    (tester) async {
      final store = fixture();
      addTearDown(store.dispose);
      store.wallet.available = 500;
      store.wallet.withdrawable = 300;
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('nav-3')));
      await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Cash out'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'GCash number'),
        '09171234567',
      );
      await tapVisible(tester, find.text('Review cash out'));
      expect(find.text('Processing fee (test mode)'), findsOneWidget);
      expect(find.text('Minimum cash out'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(WalletAction),
          matching: find.text('Withdrawable earnings'),
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Confirm cash out'));
      expect(store.wallet.available, 400);
      expect(store.wallet.withdrawable, 200);
      expect(store.transactions.first.type, 'Cash Out');
      expect(store.transactions.first.amount, -100);
      expect(find.byType(WalletAction), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final size in [
    const Size(320, 700),
    const Size(375, 812),
    const Size(1440, 900),
    const Size(640, 320),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'account screens fit $size, text ${scale}x with one scroll area',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = fixture();
          addTearDown(store.dispose);
          await tester.pumpWidget(app(store, scale: scale));
          await tester.pumpAndSettle();
          for (final tab in [1, 3, 4]) {
            await tapVisible(tester, find.byKey(ValueKey('nav-$tab')));
            final shell = find.byType(Shell);
            expect(tester.getSize(shell).width, math.min(420, size.width));
            final vertical = find.descendant(
              of: shell,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is SingleChildScrollView &&
                    widget.scrollDirection == Axis.vertical,
              ),
            );
            expect(vertical, findsOneWidget);
            final bar = tester.widget<Scrollbar>(
              find
                  .descendant(of: shell, matching: find.byType(Scrollbar))
                  .first,
            );
            final view = tester.widget<SingleChildScrollView>(vertical);
            expect(identical(bar.controller, view.controller), isTrue);
            expect(bar.controller!.position.maxScrollExtent, greaterThan(0));
            final top = tester
                .getTopLeft(find.byKey(const ValueKey('section-page-header')))
                .dy;
            final end = find.text(
              tab == 1
                  ? 'Status'
                  : tab == 3
                  ? 'All activity'
                  : 'Log out',
            );
            await tester.ensureVisible(end);
            await tester.pumpAndSettle();
            expect(
              tester
                  .getTopLeft(find.byKey(const ValueKey('section-page-header')))
                  .dy,
              top,
            );
            final nav = tester
                .getTopLeft(find.byType(ErrandlyBottomNavigation))
                .dy;
            expect(tester.getBottomRight(end).dy, lessThan(nav));
            expect(tester.takeException(), isNull, reason: 'tab $tab');
          }
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets(
    'status picker keeps counts and shows compact Posted empty state',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = fixture();
      addTearDown(store.dispose);
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('nav-1')));
      expect(find.text('Posted (8)'), findsOneWidget);
      await selectErrandStatus(tester, 'Cancelled');
      store.errands.removeWhere((e) => e.status == ErrandStatus.posted);
      store.refresh();
      await tester.pumpAndSettle();
      await selectErrandStatus(tester, 'Posted');
      expect(find.text('No posted errands yet'), findsOneWidget);
      expect(find.byKey(const ValueKey('my-errands-post')), findsNothing);
      expect(find.byKey(const ValueKey('nav-2')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'wallet previews five, expands rules and opens lazy full history and receipts',
    (tester) async {
      final store = fixture();
      addTearDown(store.dispose);
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('nav-3')));
      expect(find.byType(WalletEntryCard), findsNWidgets(5));
      await tapVisible(tester, find.text('Fees and wallet rules'));
      expect(
        find.textContaining('Minimum top-up and cash-out'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('All activity'));
      expect(find.byType(WalletHistoryPage), findsOneWidget);
      final list = tester.widget<ListView>(find.byType(ListView));
      final scrollbar = tester.widget<Scrollbar>(find.byType(Scrollbar).first);
      expect(identical(list.controller, scrollbar.controller), isTrue);
      expect(list.semanticChildCount, 16);
      expect(find.byType(WalletEntryCard).evaluate().length, lessThan(16));
      final latest = store.transactions.first;
      await tapVisible(tester, find.byKey(ValueKey('receipt-${latest.id}')));
      expect(find.byType(TransactionReceipt), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Close receipt'));
      await store.logout();
      await tester.pumpAndSettle();
      expect(find.byType(WalletEntryCard), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'profile previews four per tab, full lists scroll, editing and privacy save',
    (tester) async {
      final store = fixture();
      addTearDown(store.dispose);
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('nav-4')));
      expect(find.byType(ProfileErrandCard), findsNWidgets(4));
      await tapVisible(tester, find.byKey(const ValueKey('profile-view-all')));
      expect(find.byType(ProfileActivityPage), findsOneWidget);
      expect(
        tester.widget<ListView>(find.byType(ListView)).semanticChildCount,
        16,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      for (final label in ['Completed', 'Reviews']) {
        await tapVisible(tester, find.widgetWithText(ChoiceChip, label));
        expect(
          find.byType(
            label == 'Reviews' ? ProfileReviewCard : ProfileErrandCard,
          ),
          findsNWidgets(4),
        );
      }
      await tapVisible(tester, find.text('Edit profile'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'),
        'Anna Updated',
      );
      await tapVisible(tester, find.text('Save changes'));
      expect(store.user.name, 'Anna Updated');
      final phone = find.byType(DropdownButtonFormField<String>).first;
      await tapVisible(tester, phone);
      await tester.tap(find.text('Public').last);
      await tester.pumpAndSettle();
      expect(store.user.phonePrivacy, 'Public');
      expect(find.text('Log out'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

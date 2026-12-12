import 'package:errandly/state/errand_store.dart';
import 'package:errandly/state/presentation_controller.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/presentation.dart';
import 'package:errandly/ui/transaction_receipt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> ready(WidgetTester tester) async {
  for (int i = 0; i < 120; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (find.text('Demo paused').evaluate().isNotEmpty) fail('Demo paused');
    if (find.byType(Shell).evaluate().isNotEmpty &&
        find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      return;
    }
    if (i % 5 == 0) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
  }
  fail('Demo not ready');
}

Future<void> play(WidgetTester tester, int ticks) async {
  for (var n = 0; n < ticks; n++) {
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull, reason: 'Playback tick $n');
    if (find.text('Demo paused').evaluate().isNotEmpty) {
      fail('Paused at tick $n');
    }
  }
}

void main() {
  testWidgets('pause, explore, resume, jump, restart, retry and finish', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: LivePresentation()));
    await ready(tester);
    ErrandStore current() => tester.widget<Shell>(find.byType(Shell)).store;
    Future<void> tap(String tooltip) async {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pump();
    }

    await play(tester, 10);
    await tap('Pause');
    await tap('Collapse controls');
    await tester.tap(find.byKey(const ValueKey('nav-3')));
    await tester.pumpAndSettle();
    expect(find.text('1:10 / 1:10'), findsNothing);
    expect(find.text('0:01 / 1:10'), findsOneWidget);
    await tap('Expand controls');
    await tap('Resume');
    await ready(tester);
    await play(tester, 15);
    expect(find.byKey(const ValueKey('post-step-0')), findsOneWidget);
    await tap('Pause');
    await tap('Next phase');
    await ready(tester);
    expect(current().currentId, ParcelRun.runner);
    expect(current().errands.single.runnerId, isNull);
    await tap('Next phase');
    await ready(tester);
    expect(current().errands.single.proof('delivery'), isNotNull);
    expect(current().currentId, ParcelRun.requester);
    await tap('Previous phase');
    await ready(tester);
    expect(current().transactions.length, 1);
    expect(current().wallet.available, 120);
    await tap('Restart demo');
    await ready(tester);
    expect(current().transactions, isEmpty);
    expect(current().wallet.available, 500);
    current().wallet.available = 1;
    await tester.pump(const Duration(seconds: 1));
    for (int i = 0; i < 165; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Demo paused'), findsOneWidget);
    expect(current().errands, isEmpty);
    expect(current().transactions, isEmpty);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await ready(tester);
    await play(tester, 10);
    expect(current().transactions.length, 1);
    await tap('Next phase');
    await ready(tester);
    await tap('Next phase');
    await ready(tester);
    await play(tester, 270);
    expect(current().wallet.available, 200);
    expect(
      current().transactions.where((t) => t.type == 'Runner Earnings'),
      hasLength(1),
    );
    await tap('Restart demo');
    await ready(tester);
    expect(current().errands, isEmpty);
    expect(current().wallets[ParcelRun.runner]!.available, 120);
    await tester.pumpWidget(const SizedBox());
  });
  for (final width in [375, 320]) {
    testWidgets('70 seconds from login to receipt at $width', (tester) async {
      tester.view.physicalSize = Size(
        width.toDouble(),
        width == 320 ? 640 : 812,
      );
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final original = ErrandStore();
      addTearDown(original.dispose);
      await tester.pumpWidget(MaterialApp(home: PublicLogin(store: original)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Live Presentation Demo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Demo'));
      await ready(tester);
      final store = tester.widget<Shell>(find.byType(Shell)).store;
      expect(store.currentId, ParcelRun.requester);
      await play(tester, 195);
      final parcel = store.errands.single;
      expect(store.wallet.available, 412);
      await play(tester, 230);
      expect(store.currentId, ParcelRun.runner);
      expect(parcel.proof('delivery')?.bytes, isNotEmpty);
      await play(tester, 275);
      expect(find.text('1:10 / 1:10'), findsOneWidget);
      expect(store.wallet.available, 200);
      expect(store.wallet.withdrawable, 80);
      expect(parcel.handoffVerified, isTrue);
      expect(store.errands.single, same(parcel));
      final receipt = tester.widget<TransactionReceipt>(
        find.byType(TransactionReceipt),
      );
      expect(receipt.entry.errandId, parcel.id);
      expect(receipt.entry.amount, 80);
      expect(original.currentId, isNull);
      await tester.tap(find.byTooltip('Exit demo'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });
  }
}

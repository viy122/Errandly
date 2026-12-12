import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:errandly/models/wallet_rates.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';

void main() {
  test(
    'conversion is 1 to 1; top-ups do not increase withdrawable earnings',
    () {
      expect(WalletRates.coinsForTopUp(50), 50);
      expect(WalletRates.coinsForTopUp(100), 100);
      expect(WalletRates.coinsForTopUp(200), 200);
      expect(WalletRates.coinsForTopUp(500), 500);
      expect(WalletRates.pesosForCashOut(55), 55);
      expect(WalletRates.pesosForCashOut(110), 110);
      expect(WalletRates.pesosForCashOut(220), 220);
      expect(WalletRates.pesosForCashOut(40), 40);
      final s = ErrandStore()..demo();
      final before = s.wallet.available;
      final earned = s.wallet.withdrawable;
      s.topUp(100);
      expect(s.wallet.withdrawable, earned);
      expect(s.wallet.available, before + 100);
      s.cashOut(100, '09171234567');
      expect(s.wallet.available, before);
      expect(s.transactions.first.amount, -100);
      expect(s.transactions.first.note, contains('₱100'));
      expect(s.notifications.first.text, contains('₱100'));
    },
  );

  testWidgets('top-up shows pesos paid and coins received before confirming', (
    tester,
  ) async {
    final s = ErrandStore()..demo();
    final before = s.wallet.available;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WalletAction(store: s)),
      ),
    );
    expect(find.text('You pay in pesos'), findsOneWidget);
    expect(find.text('100 CY'), findsOneWidget);
    expect(s.wallet.available, before);
    await tester.tap(find.widgetWithText(ChoiceChip, '₱200'));
    await tester.pumpAndSettle();
    expect(find.text('200 CY'), findsOneWidget);
    expect(s.wallet.available, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cash-out preview matches the confirmed peso payout', (
    tester,
  ) async {
    final s = ErrandStore()..demo();
    final before = s.wallet.available;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WalletAction(store: s, cashout: true)),
      ),
    );
    expect(find.text('₱100'), findsOneWidget);
    final amount = find.widgetWithText(
      TextFormField,
      'Amount to cash out (CY)',
    );
    await tester.enterText(amount, '200');
    await tester.pumpAndSettle();
    expect(find.text('₱200'), findsOneWidget);
    await tester.enterText(amount, '100');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'GCash number'),
      '09171234567',
    );
    await tester.tap(find.text('Review cash out'));
    await tester.pumpAndSettle();
    expect(find.text('₱100'), findsOneWidget);
    expect(s.wallet.available, before);
    await tester.tap(find.text('Confirm cash out'));
    await tester.pumpAndSettle();
    expect(s.wallet.available, before - 100);
    expect(s.transactions.first.note, contains('₱100'));
    expect(tester.takeException(), isNull);
  });
}

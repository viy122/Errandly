import 'package:flutter_test/flutter_test.dart';
import 'package:errandly/models/entities.dart';
import 'package:errandly/models/wallet_rates.dart';
import 'package:errandly/data/entity_codec.dart';
import 'package:errandly/state/errand_store.dart';

UserProfile newcomer(String id, {String phone = '09180000001'}) =>
    UserProfile(
        id: id,
        name: 'New User',
        email: '$id@example.invalid',
        phone: phone,
        verified: false,
      )
      ..emailVerified = true
      ..phoneVerified = true
      ..idVerified = true;
Errand task(String owner, String id, {double fee = 100}) => Errand(
  id: id,
  ownerId: owner,
  title: 'Test',
  category: 'Delivery',
  description: 'Test',
  pickup: 'Store',
  destination: 'Home',
  budget: 0,
  fee: fee,
  distance: 500,
  deadline: DateTime.now().add(const Duration(days: 1)),
);

void main() {
  test('service fee has a minimum and centavo rounding; historical fee survives hydration', () {
    expect(WalletRates.serviceFee(40), 5);
    expect(WalletRates.serviceFee(50), 5);
    expect(WalletRates.serviceFee(75), 7.5);
    expect(WalletRates.serviceFee(125.55), 12.56);
    final e = task('anna', 'historical');
    final json = {
      ...errandJson(e),
      'ownerId': 'anna',
      'postedAt': DateTime.now().toIso8601String(),
      'budgetCurrency': 'PHP',
      'serviceFee': 5,
      'promoDiscount': 0,
      'status': 'posted',
      'runnerId': null,
      'progress': -1,
      'actualCost': null,
      'receipt': false,
      'itemPhoto': false,
      'handoffVerified': false,
      'pin': null,
      'cancellationReason': null,
      'history': <String, dynamic>{},
    };
    expect(errandFromJson(json).serviceFee, 5);
    expect(errandFromJson(json).total, 105);
  });
  test('welcome promo is one time, service-fee only and restored separately on cancellation', () {
    final s = ErrandStore();
    addTearDown(s.dispose);
    s.register(newcomer('new-a'));
    s.verify();
    s.verify();
    expect(s.wallet.activePromo, 5);
    expect(s.wallet.available, 0);
    expect(s.wallet.withdrawable, 0);
    expect(
      s.transactions.where((t) => t.type == 'Welcome Reward'),
      hasLength(1),
    );
    s.topUp(100);
    final e = task('new-a', 'promo', fee: 40);
    s.post(e, 'Errandly Wallet');
    expect(e.serviceFee, 5);
    expect(e.promoDiscount, 5);
    expect(s.wallet.available, 60);
    expect(s.wallet.activePromo, 0);
    expect(s.wallet.withdrawable, 0);
    s.cancel(e, 'No longer needed');
    expect(s.wallet.available, 100);
    expect(s.wallet.activePromo, 5);
    expect(s.wallet.withdrawable, 0);
    expect(() => s.cashOut(100, '09171234567'), throwsStateError);
    s.register(newcomer('new-b', phone: '+639180000001'));
    s.verify();
    expect(s.wallet.activePromo, 0);
  });
  test('expired discounts cannot be used or revived; earned refunds preserve their source', () {
    final s = ErrandStore()..demo('anna');
    addTearDown(s.dispose);
    s.wallet.available = 200;
    s.wallet.withdrawable = 200;
    s.wallet.promo = 5;
    s.wallet.promoExpiresAt = DateTime.now().subtract(const Duration(days: 1));
    final e = task('anna', 'earned');
    s.post(e, 'Errandly Wallet');
    expect(e.promoDiscount, 0);
    expect(s.wallet.withdrawable, 90);
    s.cancel(e, 'Refund');
    expect(s.wallet.available, 200);
    expect(s.wallet.withdrawable, 200);
    expect(s.wallet.activePromo, 0);
    expect(() => s.cashOut(99, '09171234567'), throwsStateError);
    expect(() => s.topUp(50), throwsStateError);
    s.cashOut(100, '09171234567');
    expect(s.wallet.withdrawable, 100);
    expect(s.transactions.first.pesoAmount, 100);
  });
}

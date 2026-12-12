import 'package:errandly/models/entities.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/state/personal_preferences.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/marketplace.dart';
import 'package:errandly/ui/role_dashboard.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

class ModeStorage implements PreferenceStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String document) async => value = document;
}

Errand modeErrand(String id, String owner) => Errand(
  id: id,
  ownerId: owner,
  title: 'Errand $id',
  category: 'Delivery',
  description: 'Bring a sealed envelope.',
  pickup: 'Public pickup',
  destination: 'Public delivery',
  area: 'Test city',
  budget: 0,
  fee: 20,
  distance: 1000,
  deadline: DateTime.now().add(const Duration(days: 1)),
);

Widget modesApp(ErrandStore store, {double scale = 1}) => MaterialApp(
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
  test('a single identity keeps profile, ledger, both histories and role-specific reviews', () async {
    final store = ErrandStore(
      preferences: PersonalPreferences(storage: ModeStorage()),
    );
    addTearDown(store.dispose);
    await store.initialize();
    await store.login('anna@example.com', 'demo123');
    store.errands.clear();
    store.reviews.clear();
    final request = modeErrand('posted', 'anna');
    final job = modeErrand('accepted', 'ben');
    store.post(request, 'Errandly Wallet');
    store.errands.add(job);
    final balance = store.wallet.available;
    final ledgerCount = store.transactions.length;
    final profile = store.user;
    final wallet = store.wallet;
    store.blocked['anna'] = {'maria'};
    store.reports.add(Report('anna', 'Other', 'Saved report'));
    store.setMode(true);
    await store.accept(job);
    store.setMode(false);
    expect(store.currentId, 'anna');
    expect(identical(store.user, profile), isTrue);
    expect(identical(store.wallet, wallet), isTrue);
    expect(store.wallet.available, balance);
    expect(store.transactions.length, ledgerCount);
    expect(store.requests, [request]);
    expect(store.jobs, [job]);
    expect(store.blocked['anna'], {'maria'});
    expect(store.reports.single.description, 'Saved report');
    expect(job.runnerId, 'anna');
    expect(job.status, ErrandStatus.accepted);
    expect(() => store.accept(request), throwsStateError);
    expect(store.runnerOpportunities, isNot(contains(request)));
    final finishedRequest = modeErrand('finished-request', 'anna')
      ..status = ErrandStatus.completed;
    final finishedJob = modeErrand('finished-job', 'ben')
      ..status = ErrandStatus.completed
      ..runnerId = 'anna';
    store.errands.addAll([finishedRequest, finishedJob]);
    store.reviews.addAll([
      Review(finishedRequest.id, 'ben', 'anna', 4, 'Requester review', {}),
      Review(finishedJob.id, 'ben', 'anna', 5, 'Runner review', {}),
    ]);
    expect(store.ratingInMode, 4);
    expect(store.reviewsInMode.single.text, 'Requester review');
    expect(profileErrands(store, 'Completed'), [finishedRequest]);
    store.setMode(true);
    expect(store.ratingInMode, 5);
    expect(store.reviewsInMode.single.text, 'Runner review');
    expect(profileErrands(store, 'Completed'), [finishedJob]);
    expect(store.completedInMode, 1);
    expect(store.wallet.available, balance);
  });

  test('saved mode survives a new preference instance, logout and credential login', () async {
    final storage = ModeStorage();
    final first = ErrandStore(
      preferences: PersonalPreferences(storage: storage),
    );
    addTearDown(first.dispose);
    await first.initialize();
    await first.login('anna@example.com', 'demo123');
    first.setMode(true);
    // Explicitly await device persistence for this restart test.
    await first.preferences.setRole('anna', true);
    await first.logout();
    final restored = ErrandStore(
      preferences: PersonalPreferences(storage: storage),
    );
    addTearDown(restored.dispose);
    await restored.initialize();
    await restored.login('anna@example.com', 'demo123');
    expect(restored.currentId, 'anna');
    expect(restored.runnerMode, isTrue);
    restored.setMode(false);
    await restored.logout();
    await restored.login('anna@example.com', 'demo123');
    expect(restored.runnerMode, isFalse);
    restored.user.verified = false;
    restored.setMode(true);
    expect(() => restored.accept(restored.errands.first), throwsStateError);
    expect(
      () => restored.post(modeErrand('forbidden', 'anna'), 'Errandly Wallet'),
      throwsStateError,
    );
    expect(restored.isSupport, isFalse);
  });

  testWidgets(
    'post then accept in the other mode without losing either transaction',
    (tester) async {
      final store = ErrandStore(
        preferences: PersonalPreferences(storage: ModeStorage()),
      );
      addTearDown(store.dispose);
      await store.initialize();
      await store.login('anna@example.com', 'demo123');
      store.errands.clear();
      await tester.pumpWidget(ErrandlyApp(store: store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('nav-2')));
      for (final entry in {
        'Errand title': 'My new request',
        'Description': 'Bring a sealed envelope.',
        'Pickup address': 'Public pickup',
        'Delivery address': 'Public delivery',
        'Listing area / city': 'Test city',
      }.entries) {
        if (entry.key == 'Pickup address') {
          await tapVisible(tester, find.text('Continue'));
        }
        final field = find.widgetWithText(TextFormField, entry.key);
        await tester.ensureVisible(field);
        await tester.enterText(field, entry.value);
      }
      await tapVisible(tester, find.text('Continue'));
      await tapVisible(tester, find.text('Continue'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item / purchase budget (₱)'),
        '0',
      );
      await tapVisible(tester, find.text('Review errand'));
      await tapVisible(tester, find.text('Confirm and post errand'));
      final own = store.requests.single;
      final balance = store.wallet.available;
      final ledger = store.transactions.length;
      final other = modeErrand('other-user', 'ben');
      store.errands.add(other);
      store.refresh();
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      await tapVisible(tester, find.byKey(const ValueKey('mode-runner')));
      expect(find.byType(Marketplace), findsOneWidget);
      expect(find.byType(ErrandlyBottomNavigation), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'View & Accept'),
        findsOneWidget,
      );
      expect(store.runnerOpportunities, isNot(contains(own)));
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'View & Accept'),
      );
      await tapVisible(tester, find.text('Accept Errand'));
      await tapVisible(tester, find.text('Yes, accept'));
      expect(other.runnerId, 'anna');
      expect(other.status, ErrandStatus.accepted);
      // Close the existing detail surface before returning to the dashboard.
      await tapVisible(tester, find.byTooltip('Close details'));
      await tapVisible(tester, find.byKey(const ValueKey('nav-0')));
      await tapVisible(tester, find.byKey(const ValueKey('mode-requester')));
      expect(find.byType(RequesterDashboard), findsOneWidget);
      expect(store.currentId, 'anna');
      expect(store.wallet.available, balance);
      expect(store.transactions.length, ledger);
      expect(store.requests, contains(own));
      expect(store.jobs, contains(other));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final width in [320.0, 375.0, 1440.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'mode switcher changes the full UI at $width and ${scale}x text',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = ErrandStore(
            preferences: PersonalPreferences(storage: ModeStorage()),
          )..demo('anna');
          addTearDown(store.dispose);
          await tester.pumpWidget(modesApp(store, scale: scale));
          await tester.pumpAndSettle();
          final identity = store.currentId;
          final balance = store.wallet.available;
          expect(find.byType(RequesterDashboard), findsOneWidget);
          final greeting = tester.getTopLeft(find.text('Hi, Anna')).dy;
          final switcher = tester
              .getTopLeft(find.byKey(const ValueKey('dashboard-mode-switch')))
              .dy;
          expect(switcher, greaterThan(greeting));
          await tapVisible(tester, find.byKey(const ValueKey('mode-runner')));
          expect(find.byType(Marketplace), findsOneWidget);
          expect(
            tester
                .widget<ErrandlyBottomNavigation>(
                  find.byType(ErrandlyBottomNavigation),
                )
                .runnerMode,
            isTrue,
          );
          expect(find.text('Find Errands'), findsWidgets);
          await tapVisible(
            tester,
            find.byKey(const ValueKey('mode-requester')),
          );
          expect(find.byType(RequesterDashboard), findsOneWidget);
          expect(
            tester
                .widget<ErrandlyBottomNavigation>(
                  find.byType(ErrandlyBottomNavigation),
                )
                .runnerMode,
            isFalse,
          );
          expect(store.currentId, identity);
          expect(store.wallet.available, balance);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}

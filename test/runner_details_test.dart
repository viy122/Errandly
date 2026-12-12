import 'dart:io';

import 'package:errandly/data/proof_picker.dart';
import 'package:errandly/models/entities.dart';
import 'package:errandly/models/proof_image.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/components.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/runner_errand_details.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

final proofBytes = File('test/fixtures/proof-receipt.png').readAsBytesSync();
SelectedProof proof(String name) =>
    SelectedProof(name: name, bytes: proofBytes);

class RetryProofStore extends ErrandStore {
  int tries = 0;
  @override
  Future<void> uploadProof(
    Errand errand,
    double cost, {
    required bool receipt,
    required bool photo,
    SelectedProof? receiptFile,
    SelectedProof? itemFile,
  }) async {
    if (++tries == 1) throw StateError('Connection interrupted. Try again.');
    await super.uploadProof(
      errand,
      cost,
      receipt: receipt,
      photo: photo,
      receiptFile: receiptFile,
      itemFile: itemFile,
    );
  }
}

(ErrandStore, Errand) detailFixture({
  bool pesos = true,
  int stage = 2,
  ErrandStore? initialStore,
}) {
  final store = initialStore ?? ErrandStore();
  store.demo('ben');
  final errand = Errand(
    id: 'runner-detail',
    ownerId: 'anna',
    title: 'Buy groceries and stationery',
    category: 'Delivery',
    description: 'Collect the requested groceries and stationery.',
    pickup: 'Ground floor reception at the public market beside the transport terminal, Nasugbu, Batangas',
    destination: 'Second floor library reception, Community Center Building, Nasugbu, Batangas',
    instructions: 'Please keep the receipt. Leave the parcel with the receptionist and call on arrival.',
    budget: 150,
    fee: 40,
    distance: 6250,
    pesoPurchase: pesos,
    deadline: DateTime.now().add(const Duration(days: 1)),
  );
  store.errands.add(errand);
  store.accept(errand);
  for (var i = 0; i < stage; i++) {
    if (errand.progress == 2) {
      store.uploadProof(errand, 120, receipt: true, photo: true);
    }
    store.advance(errand);
  }
  return (store, errand);
}

Widget detailsApp(
  ErrandStore store,
  Errand errand, {
  double scale = 1,
  ProofPicker? picker,
}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: WebAppViewport(child: child!),
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => sheet(
          context,
          TaskDetails(store: store, errand: errand, proofPicker: picker),
          showDragHandle: false,
          backgroundColor: const Color(0xFFFAF9F5),
        ),
        child: const Text('Open details'),
      ),
    ),
  ),
);

void main() {
  for (final width in [320.0, 420.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Runner details wrap and keep keyboard actions reachable at $width, ${scale}x',
        (tester) async {
          tester.view.physicalSize = Size(width, 850);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          final (store, errand) = detailFixture();
          addTearDown(store.dispose);
          await tester.pumpWidget(detailsApp(store, errand, scale: scale));
          await tapVisible(tester, find.text('Open details'));
          expect(find.text('YOUR JOB'), findsNothing);
          expect(find.byType(DetailGrid), findsNothing);
          expect(find.text('At pickup'), findsOneWidget);
          expect(find.text('Proof of purchase'), findsOneWidget);
          final header = find.byKey(const ValueKey('runner-details-header'));
          final headerTop = tester.getTopLeft(header).dy;
          final body = find.byKey(const ValueKey('runner-details-body'));
          final scrollView = tester.widget<SingleChildScrollView>(body);
          expect(
            find.descendant(
              of: find.byType(TaskDetails),
              matching: find.byType(SingleChildScrollView),
            ),
            findsOneWidget,
          );
          final bar = tester.widget<Scrollbar>(
            find
                .descendant(
                  of: find.byType(TaskDetails),
                  matching: find.byType(Scrollbar),
                )
                .first,
          );
          expect(identical(bar.controller, scrollView.controller), isTrue);
          expect(
            tester
                .getRect(find.byKey(const ValueKey('runner-current-stage')))
                .bottom,
            lessThanOrEqualTo(tester.getRect(body).bottom),
          );
          for (final address in [
            errand.pickup,
            errand.destination,
            errand.instructions,
          ]) {
            final text = find.text(address);
            await tester.ensureVisible(text);
            await tester.pumpAndSettle();
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: text, matching: find.byType(RichText)),
            );
            expect(paragraph.didExceedMaxLines, isFalse);
            expect(tester.getRect(text).left, greaterThanOrEqualTo(16));
            expect(tester.getRect(text).right, lessThanOrEqualTo(width - 16));
            expect(tester.getTopLeft(header).dy, headerTop);
          }
          await tapVisible(tester, find.text('View progress history'));
          for (final label in progressLabels) {
            final text = find.descendant(
              of: find.byType(RunnerProgressHistory),
              matching: find.text(label),
            );
            expect(text, findsOneWidget);
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: text, matching: find.byType(RichText)),
            );
            expect(paragraph.didExceedMaxLines, isFalse);
          }
          final cost = find.byKey(const ValueKey('proof-actual-cost'));
          await tester.ensureVisible(cost);
          await tester.pumpAndSettle();
          await tester.enterText(cost, '120');
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();
          await tester.ensureVisible(cost);
          await tester.pumpAndSettle();
          expect(tester.getRect(cost).bottom, lessThanOrEqualTo(550));
          final save = find.widgetWithText(FilledButton, 'Save purchase proof');
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();
          expect(tester.getRect(save).bottom, lessThanOrEqualTo(550));
          await tester.ensureVisible(
            find.byKey(const ValueKey('runner-more-actions')),
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .getRect(find.byKey(const ValueKey('runner-more-actions')))
                .bottom,
            lessThanOrEqualTo(550),
          );
          expect(tester.getTopLeft(header).dy, headerTop);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  for (final pesos in [true, false]) {
    testWidgets(
      'proof validation, replacement and payment terms preserve ${pesos ? 'PHP' : 'CY'}',
      (tester) async {
        tester.view.physicalSize = const Size(420, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final (store, errand) = detailFixture(pesos: pesos);
        addTearDown(store.dispose);
        var picks = 0;
        await tester.pumpWidget(
          detailsApp(
            store,
            errand,
            picker: () async => proof('proof-${++picks}.png'),
          ),
        );
        await tapVisible(tester, find.text('Open details'));
        final save = find.widgetWithText(FilledButton, 'Save purchase proof');
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        await tapVisible(tester, find.byKey(const ValueKey('choose-receipt')));
        await tapVisible(tester, find.byKey(const ValueKey('choose-item')));
        expect(find.text('proof-1.png'), findsOneWidget);
        expect(find.text('proof-2.png'), findsOneWidget);
        await tapVisible(tester, save);
        expect(
          find.textContaining('Enter the actual cost between'),
          findsOneWidget,
        );
        expect(errand.proofFiles, isEmpty);
        await tester.enterText(
          find.byKey(const ValueKey('proof-actual-cost')),
          '151',
        );
        await tapVisible(tester, save);
        expect(errand.actualCost, isNull);
        await tester.enterText(
          find.byKey(const ValueKey('proof-actual-cost')),
          '120',
        );
        await tapVisible(tester, save);
        expect(errand.actualCost, 120);
        expect(errand.proofFiles.length, 2);
        expect(find.text('Attached'), findsNWidgets(2));
        await tapVisible(tester, find.byKey(const ValueKey('choose-receipt')));
        expect(find.text('proof-3.png'), findsOneWidget);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Update purchase proof'),
        );
        expect(errand.proof('receipt')!.name, 'proof-3.png');
        expect(errand.proof('item')!.name, 'proof-2.png');
        await tapVisible(tester, find.text('Payment details'));
        final payment = find.byType(RunnerPaymentSummary);
        expect(
          find.descendant(
            of: payment,
            matching: find.text(errand.purchaseAmount(150)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: payment,
            matching: find.text(errand.purchaseAmount(30)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: payment, matching: find.text('40 CY')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: payment,
            matching: find.text('${money(errand.total)} CY'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: payment, matching: find.text('\u20b140')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            pesos ? 'reimbursed in pesos' : 'original coin purchase budget',
          ),
          findsOneWidget,
        );
        await tapVisible(tester, find.text('Item Purchased / Picked Up'));
        expect(errand.progress, 3);
        expect(find.text('Picked up'), findsOneWidget);
        await tapVisible(tester, find.text('Start Delivery'));
        expect(errand.progress, 4);
        await tapVisible(tester, find.text('I\u2019ve Arrived'));
        expect(errand.progress, 5);
        expect(find.text('Arrived'), findsOneWidget);
        expect(find.text('Verify handoff'), findsOneWidget);
        expect(find.text('Completion PIN: ${errand.pin}'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'More actions preserves cancellation confirmation and reporting',
    (tester) async {
      tester.view.physicalSize = const Size(320, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (store, errand) = detailFixture();
      addTearDown(store.dispose);
      await tester.pumpWidget(detailsApp(store, errand));
      await tapVisible(tester, find.text('Open details'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('runner-more-actions')),
      );
      await tapVisible(tester, find.text('Request cancellation'));
      expect(find.text('Cancel this errand?'), findsOneWidget);
      expect(errand.cancellationPending, isFalse);
      await tapVisible(tester, find.text('Request cancellation'));
      expect(errand.cancellationPending, isTrue);
      expect(find.text('Item Purchased / Picked Up'), findsNothing);
      await tapVisible(tester, find.text('Withdraw cancellation'));
      expect(errand.cancellationPending, isFalse);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('runner-more-actions')),
      );
      await tapVisible(tester, find.text('Report a problem'));
      expect(find.byType(ReportForm), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Describe the problem'),
        'Please review the pickup instructions.',
      );
      await tapVisible(tester, find.text('Submit Report'));
      expect(store.reports, isNotEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'compact proof upload keeps selected files after failure and retries',
    (tester) async {
      final retry = RetryProofStore();
      final (store, errand) = detailFixture(initialStore: retry);
      addTearDown(store.dispose);
      var picks = 0;
      await tester.pumpWidget(
        detailsApp(
          store,
          errand,
          picker: () async => proof('retry-${++picks}.png'),
        ),
      );
      await tapVisible(tester, find.text('Open details'));
      await tapVisible(tester, find.byKey(const ValueKey('choose-receipt')));
      await tapVisible(tester, find.byKey(const ValueKey('choose-item')));
      await tester.enterText(
        find.byKey(const ValueKey('proof-actual-cost')),
        '120',
      );
      final save = find.widgetWithText(FilledButton, 'Save purchase proof');
      await tapVisible(tester, save);
      expect(find.text('Connection interrupted. Try again.'), findsOneWidget);
      expect(find.text('retry-1.png'), findsOneWidget);
      expect(find.text('retry-2.png'), findsOneWidget);
      expect(errand.proofFiles, isEmpty);
      await tapVisible(tester, save);
      expect(retry.tries, 2);
      expect(errand.proofFiles.length, 2);
      expect(find.text('Attached'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'unassigned Runner and requester retain their permitted actions',
    (tester) async {
      final (store, errand) = detailFixture();
      addTearDown(store.dispose);
      store.demo('joshua');
      store.setMode(true);
      await tester.pumpWidget(detailsApp(store, errand));
      await tapVisible(tester, find.text('Open details'));
      expect(find.byKey(const ValueKey('proof-actual-cost')), findsNothing);
      expect(find.text('Item Purchased / Picked Up'), findsNothing);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('runner-more-actions')),
      );
      expect(find.text('Request cancellation'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Close details'));
      store.demo('anna');
      await tapVisible(tester, find.text('Open details'));
      expect(find.text('YOUR REQUEST'), findsOneWidget);
      expect(find.byKey(const ValueKey('runner-details-header')), findsNothing);
      expect(find.byKey(const ValueKey('proof-actual-cost')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

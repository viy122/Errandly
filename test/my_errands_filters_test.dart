import 'package:errandly/models/entities.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/marketplace.dart';
import 'package:errandly/ui/page_widgets.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

ErrandStore filterFixture() {
  final store = ErrandStore()..demo('anna');
  store.errands.clear();
  for (final status in [
    ErrandStatus.posted,
    ErrandStatus.ongoing,
    ErrandStatus.waiting,
    ErrandStatus.completed,
    ErrandStatus.cancelled,
  ]) {
    store.errands.add(
      Errand(
        id: 'filter-${status.name}',
        ownerId: 'anna',
        title: 'Request ${status.name}',
        category: 'Delivery',
        description: 'Please deliver the parcel.',
        pickup: 'Campus store',
        destination: 'Library',
        budget: 0,
        fee: 25,
        distance: 1000,
        deadline: DateTime.now().add(const Duration(days: 1)),
      )..status = status,
    );
  }
  return store;
}

Widget filterApp(ErrandStore store, double scale) => MaterialApp(
  theme: errandlyPageTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: store,
          builder: (_, _) => MyErrands(store: store, onPost: () {}),
        ),
      ),
    ),
  ),
);

void main() {
  const labels = {
    'Posted (1)': 'posted',
    'In Progress (1)': 'ongoing',
    'Awaiting Confirmation (1)': 'waiting',
    'Completed (1)': 'completed',
    'Cancelled (1)': 'cancelled',
  };
  for (final width in [320.0, 375.0, 420.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('status sheet filters work at $width with ${scale}x text', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = filterFixture();
        addTearDown(store.dispose);
        await tester.pumpWidget(filterApp(store, scale));
        await tester.pumpAndSettle();
        final trigger = find.byKey(const ValueKey('errand-status'));
        final triggerRect = tester.getRect(trigger);
        expect(triggerRect.width, width - 32);
        expect(triggerRect.height, greaterThanOrEqualTo(48));
        expect(
          triggerRect.top,
          greaterThan(
            tester
                .getBottomRight(find.byKey(const ValueKey('my-errands-post')))
                .dy,
          ),
        );
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.byIcon(Icons.expand_more), findsOneWidget);
        var selected = 'Posted';
        for (final entry in labels.entries) {
          await tapVisible(tester, trigger);
          expect(find.byType(BottomSheet), findsOneWidget);
          final sheet = find.byKey(const ValueKey('errand-status-options'));
          expect(
            find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
            findsOneWidget,
          );
          final selectedRow = find.byKey(ValueKey('status-option-$selected'));
          final background = tester.widget<Material>(
            find
                .descendant(of: selectedRow, matching: find.byType(Material))
                .first,
          );
          expect(background.color, const Color(0xFFE9F0E9));
          for (final label in labels.keys) {
            final status = label.substring(0, label.lastIndexOf(' ('));
            final row = find.byKey(ValueKey('status-option-$status'));
            final text = find.descendant(of: row, matching: find.text(label));
            expect(text, findsOneWidget);
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: text, matching: find.byType(RichText)),
            );
            expect(paragraph.didExceedMaxLines, isFalse);
            final rowRect = tester.getRect(row);
            final textRect = tester.getRect(text);
            expect(rowRect.left, greaterThanOrEqualTo(16));
            expect(rowRect.right, lessThanOrEqualTo(width - 16));
            expect(rowRect.height, greaterThanOrEqualTo(48));
            expect(textRect.left, greaterThanOrEqualTo(rowRect.left));
            expect(textRect.right, lessThanOrEqualTo(rowRect.right));
            expect(textRect.bottom, lessThanOrEqualTo(rowRect.bottom));
          }
          selected = entry.key.substring(0, entry.key.lastIndexOf(' ('));
          await tapVisible(
            tester,
            find.byKey(ValueKey('status-option-$selected')),
          );
          expect(sheet, findsNothing);
          expect(find.text(entry.key), findsOneWidget);
          expect(find.byType(CompactErrandCard), findsOneWidget);
          expect(find.text('Request ${entry.value}'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        // The open sheet and selected value reflect fresh store data.
        await tapVisible(tester, trigger);
        store.errands.first.status = ErrandStatus.waiting;
        store.refresh();
        await tester.pumpAndSettle();
        expect(find.text('Posted (0)'), findsOneWidget);
        expect(find.text('Awaiting Confirmation (2)'), findsOneWidget);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('status-option-Awaiting Confirmation')),
        );
        expect(
          find.byKey(const ValueKey('errand-status-options')),
          findsNothing,
        );
        expect(find.text('Awaiting Confirmation (2)'), findsOneWidget);
        expect(find.byType(CompactErrandCard), findsNWidgets(2));
        final selectedText = find.descendant(
          of: trigger,
          matching: find.text('Awaiting Confirmation (2)'),
        );
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: selectedText, matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          tester.getRect(selectedText).right,
          lessThanOrEqualTo(tester.getRect(trigger).right),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('empty state is compact and cancelling keeps the status', (
    tester,
  ) async {
    final store = filterFixture()..errands.clear();
    addTearDown(store.dispose);
    await tester.pumpWidget(filterApp(store, 1));
    await tester.pumpAndSettle();
    expect(find.text('Posted (0)'), findsOneWidget);
    expect(find.text('No posted errands yet'), findsOneWidget);
    expect(find.textContaining('Choose Post an errand'), findsNothing);
    final empty = find.byType(PageEmptyState);
    expect(tester.getSize(empty).height, lessThan(140));
    expect(
      tester
          .widget<Icon>(find.descendant(of: empty, matching: find.byType(Icon)))
          .size,
      AppSize.icon,
    );
    await tapVisible(tester, find.byKey(const ValueKey('errand-status')));
    await tapVisible(tester, find.byTooltip('Close status options'));
    expect(find.byKey(const ValueKey('errand-status-options')), findsNothing);
    expect(find.text('Posted (0)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short viewport lets enlarged status options scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = filterFixture();
    addTearDown(store.dispose);
    await tester.pumpWidget(filterApp(store, 2));
    await tester.pumpAndSettle();
    await selectErrandStatus(tester, 'Cancelled');
    expect(find.text('Cancelled (1)'), findsOneWidget);
    expect(find.text('Request cancelled'), findsOneWidget);
    expect(find.byKey(const ValueKey('errand-status-options')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard can open and dismiss status options', (tester) async {
    final store = filterFixture();
    addTearDown(store.dispose);
    await tester.pumpWidget(filterApp(store, 1));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('errand-status-options')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('errand-status-options')), findsNothing);
    expect(find.text('Posted (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

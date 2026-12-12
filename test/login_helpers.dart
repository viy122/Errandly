import 'package:errandly/state/errand_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> selectErrandStatus(WidgetTester tester, String status) async {
  await tapVisible(tester, find.byKey(const ValueKey('errand-status')));
  final option = find.byKey(ValueKey('status-option-$status'));
  await tester.scrollUntilVisible(
    option,
    150,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('errand-status-options')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tapVisible(tester, option);
}

Future<void> applyRunnerFilters(
  WidgetTester tester, {
  String? category,
  String? sort,
}) async {
  await tapVisible(tester, find.byKey(const ValueKey('feed-filters')));
  if (category != null) {
    await tapVisible(tester, find.byType(DropdownButtonFormField<String>));
    await tapVisible(tester, find.text(category).last);
  }
  if (sort != null) {
    await tapVisible(tester, find.byKey(ValueKey('feed-sort-$sort')));
  }
  await tapVisible(tester, find.byKey(const ValueKey('apply-feed-filters')));
}

Future<void> demoLogin(
  WidgetTester tester,
  ErrandStore store,
  String id, {
  bool? runner,
}) async {
  if (store.currentId != null) {
    await store.logout();
    await tester.pumpAndSettle();
  }
  await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    '$id@example.com',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'demo123',
  );
  await tapVisible(
    tester,
    find.descendant(
      of: find.byType(Form),
      matching: find.widgetWithText(FilledButton, 'Log in'),
    ),
  );
  final desiredRunner = runner ?? id == 'ben';
  if (store.runnerMode != desiredRunner) {
    await tapVisible(
      tester,
      find.byKey(ValueKey(desiredRunner ? 'mode-runner' : 'mode-requester')),
    );
  }
}

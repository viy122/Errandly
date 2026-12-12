import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/mobile_header.dart';
import 'package:errandly/ui/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 393.0]) {
    testWidgets(
      'page headers replace Home summary and preserve actions at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 873);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore()..demo('anna');
        addTearDown(store.dispose);
        await tester.pumpWidget(ErrandlyApp(store: store));
        await tester.pumpAndSettle();
        expect(find.byType(MobileHeader), findsOneWidget);
        final homeHeight = tester.getSize(find.byType(MobileHeader)).height;
        for (final page in [1, 3, 4, 2]) {
          await tester.tap(find.byKey(ValueKey('nav-$page')));
          await tester.pumpAndSettle();
          expect(find.byType(MobileHeader), findsNothing);
          expect(find.byType(SectionPageHeader), findsOneWidget);
          expect(
            tester.getSize(find.byType(SectionPageHeader)).height,
            lessThan(homeHeight),
          );
          expect(find.text('Wallet balance'), findsNothing);
        }
        await tester.tap(find.byTooltip('Back to My Errands'));
        await tester.pumpAndSettle();
        expect(find.text('My Errands'), findsWidgets);
        await tester.tap(find.byTooltip('Notifications'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsPage), findsOneWidget);
        await tester.tap(find.byTooltip('Close notifications'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('nav-0')));
        await tester.pumpAndSettle();
        expect(find.byType(MobileHeader), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

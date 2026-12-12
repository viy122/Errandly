import 'package:errandly/ui/map_point_picker.dart';
import 'package:errandly/ui/post_form.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/models/geo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'route_form_test.dart' show FormMaps, draftStore;

void main() {
  testWidgets(
    'narrow checkout keeps the pin, draft and totals reachable at 2x',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final store = await draftStore(
        FormMaps()
          ..response = () async =>
              const RoadRoute(meters: 3225.7, seconds: 307, points: []),
      );
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: errandlyTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: PostForm(store: store, onPublished: () {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Restored location step');
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Change pickup pin'));
      expect(tester.takeException(), isNull, reason: 'Map picker');
      final search = find.descendant(
        of: find.byType(MapPointPicker),
        matching: find.byType(TextField),
      );
      await tester.showKeyboard(search);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(search).dy, lessThanOrEqualTo(380));
      expect(tester.takeException(), isNull, reason: 'Map picker keyboard');
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Close map picker'));
      expect(tester.takeException(), isNull, reason: 'Closed map picker');
      await tap(find.text('Continue'));
      expect(tester.takeException(), isNull, reason: 'Schedule step');
      await tap(find.text('Continue'));
      expect(tester.takeException(), isNull, reason: 'Budget step');
      final budget = find.widgetWithText(
        TextFormField,
        'Item / purchase budget (₱)',
      );
      await tester.enterText(budget, '1200');
      await tester.pumpAndSettle();
      await tap(find.text('Review errand'));
      expect(tester.takeException(), isNull, reason: 'Review step');
      expect(find.text('GCash Simulation'), findsOneWidget);
      await tap(find.text('Debit / Card Simulation'));
      expect(find.text('Confirm and post errand'), findsOneWidget);
      await tap(find.byKey(const ValueKey('post-back')));
      expect(tester.widget<TextFormField>(budget).controller!.text, '1200');
      await tester.pumpWidget(const SizedBox());
    },
  );
}

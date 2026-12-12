import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/post_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 393.0]) {
    testWidgets(
      'requester center opens posting and header preserves messages at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 873);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore()..demo('anna');
        addTearDown(store.dispose);
        await tester.pumpWidget(ErrandlyApp(store: store));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('nav-2')));
        await tester.pumpAndSettle();
        expect(find.byType(PostForm), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('nav-5')));
        await tester.pumpAndSettle();
        expect(find.byType(MessagesPage), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

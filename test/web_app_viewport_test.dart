import 'dart:math' as math;

import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/mascot_splash.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'login_helpers.dart';

void main() {
  for (final width in [320.0, 375.0, 768.0, 1440.0]) {
    void viewport(WidgetTester tester) {
      final rect = tester.getRect(find.byKey(const ValueKey('app-viewport')));
      expect(rect.width, math.min(width, 420));
      expect(rect.height, 900);
      expect(rect.center.dx, width / 2);
      expect(
        MediaQuery.sizeOf(tester.element(find.byType(Scaffold).first)),
        Size(math.min(width, 420), 900),
      );
    }

    testWidgets(
      'splash, login and full-screen registration share the phone viewport at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = ErrandStore();
        addTearDown(store.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => WebAppViewport(child: child!),
            home: PublicIntroGate(child: PublicLogin(store: store)),
          ),
        );
        viewport(tester);
        expect(
          tester.getSize(find.byType(MascotSplash)).width,
          math.min(width, 420),
        );
        await tester.runAsync(
          () => precacheImage(
            const AssetImage(mascotAsset),
            tester.element(find.byType(MascotSplash)),
          ),
        );
        await tester.pumpAndSettle();
        viewport(tester);
        expect(
          tester.getSize(find.byType(PublicLogin)).width,
          math.min(width, 420),
        );
        await tapVisible(tester, find.text('Create an account'));
        viewport(tester);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(RegistrationPage), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        final sheet = tester.getRect(find.byType(RegistrationPage));
        expect(sheet.height, 900);
        final frame = tester.getRect(
          find.byKey(const ValueKey('app-viewport')),
        );
        expect(sheet.left, greaterThanOrEqualTo(frame.left));
        expect(sheet.right, lessThanOrEqualTo(frame.right));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('signed-in screens keep phone navigation at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = ErrandStore()..demo('anna');
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: errandlyTheme(),
          builder: (context, child) => WebAppViewport(child: child!),
          home: Shell(store: store),
        ),
      );
      await tester.pumpAndSettle();
      for (final tab in [0, 1, 3, 4]) {
        await tapVisible(tester, find.byKey(ValueKey('nav-$tab')));
        viewport(tester);
        expect(tester.getSize(find.byType(Shell)).width, math.min(width, 420));
        expect(find.byType(ErrandlyBottomNavigation), findsOneWidget);
        expect(find.text('YOUR ERRANDLY SPACE'), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}

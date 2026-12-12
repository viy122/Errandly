import 'dart:math' as math;

import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sizes = [
    const Size(320, 640),
    const Size(375, 812),
    const Size(768, 1024),
    const Size(1440, 900),
    const Size(640, 320),
    const Size(844, 390),
  ];

  for (final size in sizes) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('login at $size, text ${scale}x, safe areas and keyboard', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        const safe = FakeViewPadding(top: 24, bottom: 16, left: 12, right: 12);
        tester.view.padding = safe;
        tester.view.viewPadding = safe;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetViewInsets);
        final store = ErrandStore();
        addTearDown(store.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: WebAppViewport(child: child!),
            ),
            home: PublicLogin(store: store),
          ),
        );
        await tester.pumpAndSettle();

        final column = tester.getRect(
          find.byKey(const ValueKey('public-login-width')),
        );
        final viewport = tester.getRect(
          find.byKey(const ValueKey('app-viewport')),
        );
        expect(viewport.width, math.min(size.width, 420));
        expect(viewport.center.dx, closeTo(size.width / 2, .1));
        expect(column.width, viewport.width - 24);
        expect(column.center.dx, closeTo(size.width / 2, .1));
        expect(find.text('Requester'), findsNothing);
        expect(find.text('Runner'), findsNothing);
        for (final target in [
          find.widgetWithText(TextButton, 'Forgot password?'),
          find.widgetWithText(FilledButton, 'Log in'),
          find.widgetWithText(TextButton, 'Create an account'),
          find.widgetWithText(TextButton, 'Continue as Demo User'),
          find.byTooltip('Show password'),
          find.byKey(const ValueKey('login-email')),
          find.byKey(const ValueKey('login-password')),
        ]) {
          final rect = tester.getRect(target);
          expect(
            rect.height,
            greaterThanOrEqualTo(48),
            reason: '$target touch height',
          );
          expect(rect.left, greaterThanOrEqualTo(viewport.left + 12));
          expect(rect.right, lessThanOrEqualTo(viewport.right - 12));
        }
        for (final label in [
          'Welcome back',
          'Log in to your Errandly account.',
        ]) {
          final text = find.descendant(
            of: find.text(label),
            matching: find.byType(RichText),
          );
          expect(
            tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
            isFalse,
          );
        }
        expect(tester.takeException(), isNull);

        // Keyboard shrinks the usable viewport while preserving the same form.
        final keyboard = size.height < 500 ? 100.0 : 260.0;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        tester.view.padding = const FakeViewPadding(
          top: 24,
          left: 12,
          right: 12,
        );
        await tester.pumpAndSettle();
        final password = find.byKey(const ValueKey('login-password'));
        await tester.showKeyboard(password);
        await tester.enterText(password, 'demo123');
        await tester.pumpAndSettle();
        final focusedField = tester.getRect(password);
        expect(focusedField.top, greaterThanOrEqualTo(24));
        expect(focusedField.bottom, lessThanOrEqualTo(size.height - keyboard));

        final login = find.widgetWithText(FilledButton, 'Log in');
        await tester.ensureVisible(login);
        await tester.pumpAndSettle();
        final button = tester.getRect(login);
        expect(button.top, greaterThanOrEqualTo(24));
        expect(button.bottom, lessThanOrEqualTo(size.height - keyboard));
        await tester.tap(login);
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email'), findsOneWidget);
        expect(store.currentId, isNull);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

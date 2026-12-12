import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/post_form.dart';
import 'package:errandly/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget navigation({
    double scale = 1,
    bool runner = false,
    int selected = 0,
    required ValueChanged<int> onNavigate,
  }) => MaterialApp(
    // Deliberately inherit the older lime theme: navigation must override it.
    theme: errandlyTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
        textScaler: TextScaler.linear(scale),
      ),
      child: child!,
    ),
    home: Scaffold(
      body: const SizedBox.expand(key: ValueKey('page-content')),
      bottomNavigationBar: ErrandlyBottomNavigation(
        runnerMode: runner,
        selected: selected,
        onNavigate: onNavigate,
      ),
    ),
  );

  testWidgets('tab selection and pointer states use sage and green', (
    tester,
  ) async {
    var target = -1;
    await tester.pumpWidget(navigation(onNavigate: (value) => target = value));
    await tester.pumpAndSettle();
    final home = find.byKey(const ValueKey('nav-0'));
    final pill = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('nav-icon-0')),
    );
    expect((pill.decoration! as BoxDecoration).color, const Color(0xFFE9F0E9));
    final icon = tester.widget<Icon>(
      find.descendant(of: home, matching: find.byType(Icon)),
    );
    expect(icon.color, const Color(0xFF18362C));
    expect(
      tester.widget<Text>(find.text('Home')).style!.color,
      const Color(0xFF18362C),
    );
    for (final ink in tester.widgetList<InkWell>(find.byType(InkWell))) {
      expect(ink.highlightColor, const Color(0xFFE9F0E9));
      expect(ink.hoverColor, const Color(0xFFE9F0E9));
      expect(ink.focusColor, Colors.transparent);
      expect(ink.splashColor, const Color(0xFF2D5A49).withValues(alpha: .12));
    }
    final press = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('nav-3'))),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await press.up();
    await tester.pumpAndSettle();
    expect(target, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard focus has a green outline and can activate Post', (
    tester,
  ) async {
    var target = -1;
    await tester.pumpWidget(navigation(onNavigate: (value) => target = value));
    await tester.pumpAndSettle();
    for (final id in [0, 1, 2]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final focus = tester.widget<DecoratedBox>(
        find.byKey(ValueKey('nav-focus-$id')),
      );
      final border = (focus.decoration as BoxDecoration).border! as Border;
      expect(border.top.color, const Color(0xFF2D5A49));
      expect(border.top.width, 2);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(target, 2);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 420.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('raised Post remains tappable at $width and ${scale}x text', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var target = -1;
        await tester.pumpWidget(
          navigation(
            scale: scale,
            selected: 2,
            onNavigate: (value) => target = value,
          ),
        );
        await tester.pumpAndSettle();
        final circleFinder = find.byKey(const ValueKey('nav-icon-2'));
        final circle = tester.getRect(circleFinder);
        final surface = tester.getRect(
          find.byKey(const ValueKey('navigation-bar-surface')),
        );
        final nav = tester.getRect(find.byType(ErrandlyBottomNavigation));
        final body = tester.getRect(find.byKey(const ValueKey('page-content')));
        expect(circle.size, const Size(56, 56));
        expect(circle.top, lessThan(surface.top));
        expect(circle.bottom, greaterThan(surface.top));
        expect(circle.top, greaterThanOrEqualTo(nav.top));
        expect(body.bottom, lessThanOrEqualTo(circle.top));
        final decoration =
            tester.widget<AnimatedContainer>(circleFinder).decoration!
                as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
        expect(decoration.color, const Color(0xFF2D5A49));
        expect(decoration.boxShadow, isNotEmpty);
        expect(
          tester
              .widget<Icon>(
                find.descendant(of: circleFinder, matching: find.byType(Icon)),
              )
              .color,
          Colors.white,
        );
        for (final id in [0, 1, 2, 3, 4]) {
          final tap = tester.getRect(find.byKey(ValueKey('nav-$id')));
          expect(tap.width, greaterThanOrEqualTo(48));
          expect(tap.height, greaterThanOrEqualTo(48));
          expect(tap.left, greaterThanOrEqualTo(8));
          expect(tap.right, lessThanOrEqualTo(width - 8));
        }
        expect(
          tester.getRect(find.text('Post')).bottom,
          lessThan(nav.bottom - 24),
        );
        // The part raised above the visible bar must receive taps, too.
        await tester.tapAt(Offset(circle.center.dx, circle.top + 3));
        await tester.pumpAndSettle();
        expect(target, 2);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Runner retains Messages in the center with sage selection', (
    tester,
  ) async {
    var target = -1;
    await tester.pumpWidget(
      navigation(
        runner: true,
        selected: 5,
        onNavigate: (value) => target = value,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nav-2')), findsNothing);
    final icon = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('nav-icon-5')),
    );
    expect((icon.decoration! as BoxDecoration).color, const Color(0xFFE9F0E9));
    await tester.tap(find.byKey(const ValueKey('nav-5')));
    await tester.pumpAndSettle();
    expect(target, 5);
    expect(tester.takeException(), isNull);
  });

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
        expect(find.byKey(const ValueKey('nav-5')), findsNothing);
        await tester.tap(find.text('Save and exit'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('nav-5')));
        await tester.pumpAndSettle();
        expect(find.byType(MessagesPage), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

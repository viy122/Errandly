import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/components.dart';
import 'package:errandly/ui/details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder input(String label) => find.ancestor(
  of: find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label,
  ),
  matching: find.byType(TextFormField),
);

void main() {
  testWidgets('password visibility preserves the input', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: field('Password', controller, password: true)),
      ),
    );
    await tester.enterText(input('Password'), 'sample-password');
    expect(
      tester.widget<TextFormField>(input('Password')).controller!.text,
      'sample-password',
    );
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isFalse,
    );
    expect(controller.text, 'sample-password');
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
    expect(controller.text, 'sample-password');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'posting reveals the first invalid field and preserves typed data',
    (tester) async {
      tester.view.physicalSize = const Size(393, 873);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = ErrandStore()..demo('anna');
      addTearDown(store.dispose);
      await tester.pumpWidget(ErrandlyApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-2')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(input('Errand title'));
      await tester.enterText(input('Errand title'), 'Keep this draft title');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter Description'), findsOneWidget);
      final descriptionY = tester.getTopLeft(input('Description')).dy;
      expect(descriptionY, greaterThanOrEqualTo(66));
      expect(
        descriptionY,
        lessThan(tester.getTopLeft(find.text('Continue')).dy),
      );
      expect(
        tester.widget<TextFormField>(input('Errand title')).controller!.text,
        'Keep this draft title',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'chat disables empty and whitespace messages but enables real text',
    (tester) async {
      final store = ErrandStore()..demo();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatPanel(store: store, errand: store.errands.first),
          ),
        ),
      );
      await tester.pumpAndSettle();
      IconButton sendButton() => tester.widget<IconButton>(
        find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == 'Send message',
        ),
      );
      expect(sendButton().onPressed, isNull);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(sendButton().onPressed, isNull);
      await tester.enterText(
        find.byType(TextField),
        'Can you confirm the pickup?',
      );
      await tester.pump();
      expect(sendButton().onPressed, isNotNull);
      expect(
        tester.widget<TextField>(find.byType(TextField)).textInputAction,
        TextInputAction.send,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
}

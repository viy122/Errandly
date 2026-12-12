import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:errandly/data/errand_api.dart';
import 'package:errandly/data/proof_picker.dart';
import 'package:errandly/models/proof_image.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/auth.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'api_store_test.dart' show stateFor, response;
import 'login_helpers.dart';

SelectedProof imageFixture() => SelectedProof(
  name: 'document.png',
  bytes: File('test/fixtures/proof-items.png').readAsBytesSync(),
);

Widget registrationApp(
  ErrandStore store, {
  ProofPicker? picker,
  double scale = 1,
  bool constrain = true,
}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: constrain ? WebAppViewport(child: child!) : child!,
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<bool>(
              builder: (_) => RegistrationPage(store: store, picker: picker),
            ),
          ),
          child: const Text('Start registration'),
        ),
      ),
    ),
  ),
);

Finder registrationField(String id) => find.byKey(ValueKey('registration-$id'));

Future<void> fillDetails(
  WidgetTester tester, {
  String email = 'new@example.com',
}) async {
  for (final entry in {
    'name': 'New Errandly User',
    'email': email,
    'phone': '+639171234567',
    'area': 'Makati City',
    'password': 'test-password',
    'confirm': 'test-password',
  }.entries) {
    await tester.ensureVisible(registrationField(entry.key));
    await tester.enterText(registrationField(entry.key), entry.value);
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final runner in [false, true]) {
    testWidgets(
      'registration defaults to Requester despite the previous UI mode runner=$runner',
      (tester) async {
        final store = ErrandStore()..runnerMode = runner;
        addTearDown(store.dispose);
        await tester.pumpWidget(
          registrationApp(store, picker: () async => imageFixture()),
        );
        await tapVisible(tester, find.text('Start registration'));
        expect(find.text('Step 1 of 2'), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('Step 1 of 2'), findsOneWidget);
        expect(registrationField('name'), findsOneWidget);
        expect(find.text('Create your account'), findsOneWidget);
        expect(find.text('Requester'), findsNothing);
        expect(find.text('Runner'), findsNothing);
        await fillDetails(tester);
        await tapVisible(tester, find.text('Continue'));
        expect(find.text('Step 2 of 2'), findsOneWidget);
        final createAccount = find.widgetWithText(
          FilledButton,
          'Create account',
        );
        expect(tester.widget<FilledButton>(createAccount).onPressed, isNull);
        await tapVisible(tester, find.text('Create account'));
        expect(store.currentId, isNull);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('registration-consent')),
        );
        expect(tester.widget<FilledButton>(createAccount).onPressed, isNotNull);
        await tapVisible(tester, find.text('Create account'));
        expect(
          find.text('Choose an identity document image to continue.'),
          findsOneWidget,
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('registration-consent')),
        );
        expect(tester.widget<FilledButton>(createAccount).onPressed, isNull);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('registration-photo')),
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('registration-identity')),
        );
        expect(find.text('Document selected · not uploaded'), findsOneWidget);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('registration-back')),
        );
        expect(
          tester
              .widget<TextFormField>(registrationField('name'))
              .controller!
              .text,
          'New Errandly User',
        );
        expect(
          tester
              .widget<TextFormField>(registrationField('password'))
              .controller!
              .text,
          'test-password',
        );
        expect(find.text('Step 1 of 2'), findsOneWidget);
        await tapVisible(tester, find.text('Continue'));
        expect(find.text('Document selected · not uploaded'), findsOneWidget);
        expect(tester.widget<FilledButton>(createAccount).onPressed, isNull);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('registration-consent')),
        );
        expect(tester.widget<FilledButton>(createAccount).onPressed, isNotNull);
        await tapVisible(tester, find.text('Create account'));
        expect(store.currentId, isNotNull);
        expect(store.user.name, 'New Errandly User');
        expect(store.user.email, 'new@example.com');
        expect(store.user.phone, '+639171234567');
        expect(store.user.location, 'Makati City');
        expect(store.user.photo, isTrue);
        expect(store.user.verified, isFalse);
        expect(store.user.idVerified, isFalse);
        expect(store.runnerMode, isFalse);
        final accountId = store.currentId;
        store.setMode(true);
        expect(store.currentId, accountId);
        expect(store.runnerMode, isTrue);
        expect(find.byType(RegistrationPage), findsNothing);
        expect(find.text('Start registration'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'inline validation, password toggles, and changed confirmation prevent advancing',
    (tester) async {
      final store = ErrandStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(registrationApp(store));
      await tapVisible(tester, find.text('Start registration'));
      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Please enter Full name'), findsOneWidget);
      await tester.enterText(registrationField('email'), 'invalid');
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email'), findsOneWidget);
      await fillDetails(tester);
      expect(find.text('Enter a valid email'), findsNothing);
      await tapVisible(tester, find.byTooltip('Show password'));
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: registrationField('password'),
                matching: find.byType(TextField),
              ),
            )
            .obscureText,
        isFalse,
      );
      await tester.enterText(registrationField('password'), 'changed-password');
      await tester.pumpAndSettle();
      expect(find.text('Passwords must match'), findsOneWidget);
      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(store.currentId, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'image selection supports cancel, preview, replace, remove, and picker errors',
    (tester) async {
      final store = ErrandStore();
      addTearDown(store.dispose);
      var selection = 0;
      await tester.pumpWidget(
        registrationApp(
          store,
          picker: () async {
            selection++;
            if (selection == 1) return null;
            if (selection == 5) throw StateError('Choose an image up to 2 MB.');
            return imageFixture();
          },
        ),
      );
      await tapVisible(tester, find.text('Start registration'));
      await fillDetails(tester);
      await tapVisible(tester, find.text('Continue'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registration-identity')),
      );
      expect(find.text('No document selected'), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registration-identity')),
      );
      await tapVisible(tester, find.text('Preview document'));
      expect(find.text('Identity document preview'), findsOneWidget);
      expect(find.byType(Image), findsNWidgets(2));
      await tapVisible(tester, find.text('Done'));
      await tapVisible(tester, find.text('Replace document'));
      expect(find.text('document.png'), findsOneWidget);
      await tapVisible(tester, find.text('Remove document'));
      expect(find.text('No document selected'), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registration-photo')),
      );
      expect(find.text('Photo selected · local preview only'), findsOneWidget);
      await tapVisible(tester, find.text('Remove photo'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registration-photo')),
      );
      expect(find.text('Choose an image up to 2 MB.'), findsOneWidget);
      expect(store.currentId, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'terms and privacy open independently; system back preserves steps and confirms discard',
    (tester) async {
      final store = ErrandStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(registrationApp(store));
      await tapVisible(tester, find.text('Start registration'));
      await fillDetails(tester);
      await tapVisible(tester, find.text('Continue'));
      for (final title in ['Terms of Service', 'Privacy Policy']) {
        await tapVisible(tester, find.widgetWithText(TextButton, title));
        expect(find.widgetWithText(AlertDialog, title), findsOneWidget);
        await tapVisible(tester, find.text('Done'));
      }
      expect(find.text('Read terms & privacy'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 2'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Leave registration?'), findsOneWidget);
      await tapVisible(tester, find.text('Keep editing'));
      expect(find.text('Step 1 of 2'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('registration-back')));
      await tapVisible(tester, find.text('Discard and leave'));
      expect(find.byType(RegistrationPage), findsNothing);
      expect(store.currentId, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'API submission prevents duplicates, retains input on error, and uses server identity',
    (tester) async {
      final pending = Completer<http.Response>();
      final requests = <Map<String, dynamic>>[];
      final store = ErrandStore.mysql(
        ErrandApi(
          url: 'http://localhost/registration-test',
          client: MockClient((request) async {
            final data = jsonDecode(request.body) as Map<String, dynamic>;
            requests.add(data);
            if (requests.length == 1) return pending.future;
            final state = stateFor('anna');
            state['currentId'] = 'server-user';
            state['users'] = [
              {
                ...state['users'][0],
                ...data['profile'] as Map<String, dynamic>,
                'id': 'server-user',
                'verified': false,
              },
              state['users'][1],
            ];
            return response({'token': 'c' * 64, 'state': state});
          }),
        ),
      );
      addTearDown(store.dispose);
      await tester.pumpWidget(
        registrationApp(store, picker: () async => imageFixture()),
      );
      await tapVisible(tester, find.text('Start registration'));
      await fillDetails(tester);
      await tapVisible(tester, find.text('Continue'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registration-identity')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registration-consent')),
      );
      await tester.tap(find.text('Create account'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(requests.length, 1);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Creating…'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('registration-back')))
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Step 2 of 2'), findsOneWidget);
      pending.complete(
        response({'error': 'This email already has an account.'}, 409),
      );
      await tester.pumpAndSettle();
      expect(find.text('This email already has an account.'), findsOneWidget);
      expect(store.currentId, isNull);
      await tapVisible(tester, find.text('Review account details'));
      expect(
        tester
            .widget<TextFormField>(registrationField('email'))
            .controller!
            .text,
        'new@example.com',
      );
      await tester.enterText(
        registrationField('email'),
        'different@example.com',
      );
      await tapVisible(tester, find.text('Continue'));
      await tapVisible(tester, find.text('Create account'));
      expect(requests.length, 2);
      expect(requests.last['action'], 'register');
      expect(requests.last['password'], 'test-password');
      expect(
        (requests.last['profile'] as Map).containsKey('password'),
        isFalse,
      );
      expect(requests.last['profile']['email'], 'different@example.com');
      expect(requests.last.containsKey('files'), isFalse);
      expect(store.currentId, 'server-user');
      expect(store.runnerMode, isFalse);
      expect(store.user.verified, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('successful registration closes the login sheet underneath it', (
    tester,
  ) async {
    final store = ErrandStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              child: const Text('Open login'),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (context) => FilledButton(
                  child: const Text('Register from login'),
                  onPressed: () => openRegistration(
                    context,
                    store,
                    closeLogin: true,
                    picker: () async => imageFixture(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tapVisible(tester, find.text('Open login'));
    await tapVisible(tester, find.text('Register from login'));
    await fillDetails(tester);
    await tapVisible(tester, find.text('Continue'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('registration-identity')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('registration-consent')),
    );
    await tapVisible(tester, find.text('Create account'));
    expect(store.currentId, isNotNull);
    expect(find.byType(RegistrationPage), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Open login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 640),
    const Size(375, 812),
    const Size(640, 320),
    const Size(1440, 900),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'registration fits $size with ${scale}x text, safe areas and keyboard',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(
            top: 24,
            bottom: 16,
            left: 8,
            right: 8,
          );
          tester.view.viewPadding = const FakeViewPadding(
            top: 24,
            bottom: 16,
            left: 8,
            right: 8,
          );
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.view.resetViewPadding);
          addTearDown(tester.view.resetViewInsets);
          final store = ErrandStore();
          addTearDown(store.dispose);
          await tester.pumpWidget(registrationApp(store, scale: scale));
          await tapVisible(tester, find.text('Start registration'));
          final page = find.byType(RegistrationPage);
          expect(
            find.descendant(
              of: page,
              matching: find.byType(SingleChildScrollView),
            ),
            findsOneWidget,
          );
          await fillDetails(tester);
          final keyboard = size.height < 500 ? 80.0 : 260.0;
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
          await tester.pumpAndSettle();
          final button = find.widgetWithText(FilledButton, 'Continue');
          final viewport = tester.getRect(find.byType(SingleChildScrollView));
          expect(
            viewport.bottom,
            lessThanOrEqualTo(tester.getTopLeft(button).dy),
          );
          if (size.height >= 640) {
            final confirm = tester.getRect(registrationField('confirm'));
            expect(confirm.bottom, lessThanOrEqualTo(viewport.bottom));
            expect(confirm.top, greaterThanOrEqualTo(viewport.top));
          }
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
          expect(
            tester.getBottomRight(button).dy,
            lessThanOrEqualTo(size.height - keyboard),
          );
          await tapVisible(tester, button);
          tester.view.viewInsets = FakeViewPadding.zero;
          await tester.pumpAndSettle();
          expect(find.text('Step 2 of 2'), findsOneWidget);
          final consent = tester.getRect(
            find.byKey(const ValueKey('registration-consent')),
          );
          expect(
            consent.left,
            lessThan(tester.getTopLeft(find.text('I agree to the')).dx),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('desktop registration is centered and limited to 480 pixels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = ErrandStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(registrationApp(store, constrain: false));
    await tapVisible(tester, find.text('Start registration'));
    final body = tester.getRect(find.byType(SingleChildScrollView));
    expect(body.width, 480);
    expect(body.center.dx, 720);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'welcome and login open account details directly without an account role selector',
    (tester) async {
      final store = ErrandStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(MaterialApp(home: Welcome(store: store)));
      await tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Create an account'),
      );
      expect(find.byType(RegistrationPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('registration-back')));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
      await tapVisible(
        tester,
        find.widgetWithText(TextButton, 'Create an account'),
      );
      expect(find.byType(RegistrationPage), findsOneWidget);
      expect(find.byType(SegmentedButton<bool>), findsNothing);
      expect(
        ModalRoute.of(tester.element(find.byType(RegistrationPage))),
        isA<PageRoute>(),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

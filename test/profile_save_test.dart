import 'dart:async';
import 'dart:convert';

import 'package:errandly/data/errand_api.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'api_store_test.dart' show response, stateFor;

ErrandStore connected(Future<http.Response> Function(http.Request) save) =>
    ErrandStore.mysql(
      ErrandApi(
        url: 'http://localhost/api',
        client: MockClient((r) async {
          final data = jsonDecode(r.body);
          if (data['action'] == 'demo') {
            return response({
              'token': 'profile-session',
              'state': stateFor('anna'),
            });
          }
          expect(data['action'], 'profile');
          return save(r);
        }),
      ),
    );

void main() {
  test(
    'rejected profile save leaves confirmed identity and privacy unchanged',
    () async {
      final s = connected((r) async {
        final profile = jsonDecode(r.body)['profile'];
        expect(profile['name'], 'Edited name');
        expect(profile['emailPrivacy'], 'Public');
        expect(profile['email'], 'anna@example.com');
        expect(profile.containsKey('password'), isFalse);
        return response({'error': 'Save rejected'}, 409);
      });
      addTearDown(s.dispose);
      await s.demo('anna');
      await expectLater(
        s.saveProfile(
          changes: {'name': 'Edited name', 'emailPrivacy': 'Public'},
        ),
        throwsStateError,
      );
      expect(s.user.name, 'Anna Cruz');
      expect(s.user.emailPrivacy, 'Private');
      expect(s.connectionError, 'Save rejected');
      expect(s.busy, isFalse);
    },
  );
  test(
    'profile changes appear only after successful server confirmation',
    () async {
      final saved = Completer<http.Response>();
      final s = connected((_) => saved.future);
      addTearDown(s.dispose);
      await s.demo('anna');
      final future = s.saveProfile(
        changes: {'name': 'Confirmed name', 'phonePrivacy': 'Friends Only'},
      );
      expect(s.user.name, 'Anna Cruz');
      expect(s.user.phonePrivacy, 'Private');
      expect(s.busy, isTrue);
      final state = stateFor('anna');
      state['users'][0]['name'] = 'Confirmed name';
      state['users'][0]['phonePrivacy'] = 'Friends Only';
      saved.complete(response({'state': state}));
      await future;
      expect(s.user.name, 'Confirmed name');
      expect(s.user.phonePrivacy, 'Friends Only');
      expect(s.busy, isFalse);
    },
  );
  testWidgets(
    'failed edit preserves the form draft without changing the profile',
    (tester) async {
      final s = connected(
        (_) async => response({'error': 'Profile could not be saved'}, 409),
      );
      addTearDown(s.dispose);
      await s.demo('anna');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EditProfile(store: s)),
        ),
      );
      final name = find.widgetWithText(TextFormField, 'Full name');
      await tester.enterText(name, 'Unsaved draft name');
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(s.user.name, 'Anna Cruz');
      expect(
        tester.widget<TextFormField>(name).controller!.text,
        'Unsaved draft name',
      );
      expect(find.byType(EditProfile), findsOneWidget);
      expect(find.text('Profile could not be saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'privacy controls show only confirmed values after a failed save',
    (tester) async {
      final saved = Completer<http.Response>();
      final s = connected((_) => saved.future);
      addTearDown(s.dispose);
      await s.demo('anna');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: s,
              builder: (context, _) => SingleChildScrollView(
                child: ProfilePage(
                  store: s,
                  onSaved: () {},
                  onFriends: () {},
                  onSafety: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final phone = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(phone);
      await tester.tap(phone);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Public').last);
      await tester.pump();
      expect(s.user.phonePrivacy, 'Private');
      expect(s.busy, isTrue);
      expect(
        tester.widget<DropdownButtonFormField<String>>(phone).onChanged,
        isNull,
      );
      saved.complete(response({'error': 'Privacy save failed'}, 409));
      await tester.pumpAndSettle();
      expect(s.user.phonePrivacy, 'Private');
      expect(s.busy, isFalse);
      expect(
        find.descendant(of: phone, matching: find.text('Private')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: phone, matching: find.text('Public')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

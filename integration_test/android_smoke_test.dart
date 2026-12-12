import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:errandly/data/device_session.dart';
import 'package:errandly/data/errand_api.dart';
import 'package:errandly/state/personal_preferences.dart';
import 'package:errandly/ui/intro.dart';
import 'package:errandly/ui/onboarding.dart';

class GuideStorage implements PreferenceStorage {
  GuideStorage(this.key);
  final String key;
  @override
  Future<String?> read() => SharedPreferencesAsync().getString(key);
  @override
  Future<void> write(String value) =>
      SharedPreferencesAsync().setString(key, value);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android secure plugin restores token, retry reference and logout',
    (tester) async {
      final endpoint =
          'https://native-smoke.invalid/${DateTime.now().microsecondsSinceEpoch}';
      final storage = SecureDeviceSession(endpoint);
      final clients = <ErrandApi>[];
      try {
        String? reference;
        final first = ErrandApi(
          url: endpoint,
          persistence: storage,
          client: MockClient((r) async {
            final body = jsonDecode(r.body);
            if (body['action'] == 'login') {
              return http.Response('{"token":"smoke-token"}', 200);
            }
            reference = body['requestId'];
            throw http.ClientException('Simulated lost response');
          }),
        );
        clients.add(first);
        await first.call('login');
        await expectLater(
          first.call('send', {'text': 'Smoke test'}),
          throwsStateError,
        );
        final next = ErrandApi(
          url: endpoint,
          persistence: SecureDeviceSession(endpoint),
          client: MockClient((r) async {
            expect(r.headers['Authorization'], 'Bearer smoke-token');
            expect(jsonDecode(r.body)['requestId'], reference);
            return http.Response('{}', 200);
          }),
        );
        clients.add(next);
        await next.restoreSession();
        expect(next.token, 'smoke-token');
        await next.call('send', {'text': 'Smoke test'});
        expect(jsonDecode((await storage.read())!)['pending'], isEmpty);
        next.clearSession();
        await next.flushSession();
        final reopened = ErrandApi(
          url: endpoint,
          persistence: SecureDeviceSession(endpoint),
        );
        clients.add(reopened);
        await reopened.restoreSession();
        expect(reopened.token, isNull);
      } finally {
        for (final api in clients) {
          api.close();
        }
        await SecureDeviceSession.storage.delete(key: storage.key);
      }
    },
  );
  testWidgets(
    'Android preferences keep guide completion while logo repeats on cold launch',
    (tester) async {
      final key =
          'errandly_smoke_guide_${DateTime.now().microsecondsSinceEpoch}';
      final preferences = <PersonalPreferences>[];
      Widget launch() {
        final prefs = PersonalPreferences(storage: GuideStorage(key));
        preferences.add(prefs);
        return MaterialApp(
          home: IntroGate(
            child: OnboardingGate(
              preferences: prefs,
              child: const Scaffold(body: Text('Ready for errands')),
            ),
          ),
        );
      }

      Future<void> waitForNativeWidget(Finder finder) async {
        final deadline = DateTime.now().add(const Duration(seconds: 20));
        while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsOneWidget);
      }

      Future<void> launchAndFinishIntro() async {
        // Native frames use real time. Observe the first frame because a slow
        // emulator may finish the video/watchdog before pumpWidget returns.
        var sawLaunchIntro = false;
        tester.binding.addPostFrameCallback((_) {
          sawLaunchIntro = find.byType(IntroVideo).evaluate().isNotEmpty;
        });
        await tester.pumpWidget(launch());
        expect(sawLaunchIntro, isTrue);
        if (find.byType(IntroVideo).evaluate().isNotEmpty) {
          await tester.tap(find.text('Skip intro'));
        }
        await tester.pumpAndSettle();
      }

      try {
        await launchAndFinishIntro();
        await waitForNativeWidget(find.byType(OnboardingGuide));
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Get started'));
        await tester.pumpAndSettle();
        await waitForNativeWidget(find.text('Ready for errands'));
        await tester.pumpWidget(const SizedBox());
        await launchAndFinishIntro();
        await waitForNativeWidget(find.text('Ready for errands'));
        expect(find.byType(OnboardingGuide), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox());
        for (final prefs in preferences) {
          prefs.dispose();
        }
        await SharedPreferencesAsync().remove(key);
      }
    },
  );
}

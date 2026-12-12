import 'package:errandly/ui/intro.dart';
import 'package:errandly/ui/onboarding.dart';
import 'package:errandly/state/personal_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryGuideStorage implements PreferenceStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String data) async => value = data;
}

Widget app({bool reduced = false}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: child!,
  ),
  home: const IntroGate(child: Scaffold(body: Text('Welcome to the app'))),
);

void main() {
  testWidgets('each launch plays logo but three-step guide appears only once', (
    tester,
  ) async {
    final storage = MemoryGuideStorage();
    Widget launch() => MaterialApp(
      home: IntroGate(
        child: OnboardingGate(
          preferences: PersonalPreferences(storage: storage),
          child: const Scaffold(body: Text('App ready')),
        ),
      ),
    );
    await tester.pumpWidget(launch());
    expect(find.byType(IntroVideo), findsOneWidget);
    expect(find.byType(OnboardingGuide), findsNothing);
    await tester.tap(find.text('Skip intro'));
    await tester.pumpAndSettle();
    expect(find.text('One account. Two ways to help.'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('₱100 → 100 CY'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('3. Requester confirms'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('App ready'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(launch());
    expect(find.byType(IntroVideo), findsOneWidget);
    await tester.tap(find.text('Skip intro'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingGuide), findsNothing);
    expect(find.text('App ready'), findsOneWidget);
  });

  testWidgets('skip opens app and intro repeats on each fresh launch', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump();
    expect(find.text('Skip intro'), findsOneWidget);
    await tester.tap(find.text('Skip intro'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to the app'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pump();
    expect(find.text('Skip intro'), findsOneWidget);
    expect(find.text('Welcome to the app'), findsNothing);
    await tester.tap(find.text('Skip intro'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to the app'), findsOneWidget);
  });

  testWidgets('unsupported video automatically enters app', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to the app'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion opens app without playing an intro', (
    tester,
  ) async {
    await tester.pumpWidget(app(reduced: true));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to the app'), findsOneWidget);
    expect(find.byType(IntroVideo), findsNothing);
  });

  for (final size in [const Size(320, 640), const Size(1440, 900)]) {
    testWidgets('intro remains skippable at $size and replay closes', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => replayIntro(context),
                child: const Text('Replay'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Replay'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Continue to Errandly'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Skip intro'));
      await tester.pumpAndSettle();
      expect(find.byType(IntroVideo), findsNothing);
      expect(find.text('Replay'), findsOneWidget);
    });
  }
}

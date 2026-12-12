import 'dart:async';

import 'package:errandly/data/map_services.dart';
import 'package:errandly/models/entities.dart';
import 'package:errandly/models/geo.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/state/personal_preferences.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/map_point_picker.dart';
import 'package:errandly/ui/post_form.dart';
import 'package:errandly/ui/role_dashboard.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/wizard_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'post_helpers.dart';

class WizardStorage implements PreferenceStorage {
  String? value;
  bool fail = false;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String data) async {
    if (fail) throw StateError('Storage unavailable');
    value = data;
  }
}

class WizardMaps extends MapServices {
  int requests = 0;
  Future<RoadRoute> Function()? response;
  @override
  Future<List<MapPlace>> search(String query) async => [
    MapPlace(
      query,
      query.contains('Pickup')
          ? const GeoPoint(14.5995, 120.9842)
          : const GeoPoint(14.5831, 120.9794),
    ),
  ];
  @override
  Future<RoadRoute> route(GeoPoint from, GeoPoint to) async {
    requests++;
    return response == null
        ? const RoadRoute(meters: 3225.7, seconds: 307, points: [])
        : response!();
  }
}

class DelayedPostStore extends ErrandStore {
  DelayedPostStore()
    : super(preferences: PersonalPreferences(storage: WizardStorage()));
  Completer<void>? postCompletion;
  int calls = 0;
  bool reject = true;
  @override
  Future<void> post(
    Errand errand,
    String method, {
    String budgetMethod = 'GCash Simulation',
  }) async {
    calls++;
    postCompletion = Completer<void>();
    await postCompletion!.future;
    if (reject) throw StateError('Posting could not finish. Try again.');
    await super.post(errand, method, budgetMethod: budgetMethod);
  }
}

Widget wizardApp(
  ErrandStore store, {
  VoidCallback? onPublished,
  VoidCallback? onExit,
  double scale = 1,
  double keyboard = 0,
}) => MaterialApp(
  theme: errandlyTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(scale),
      padding: const EdgeInsets.only(top: 24, bottom: 16),
      viewInsets: EdgeInsets.only(bottom: keyboard),
    ),
    child: child!,
  ),
  home: PostForm(
    store: store,
    onPublished: onPublished ?? () {},
    onExit: onExit,
  ),
);

Future<ErrandStore> wizardStore({
  WizardStorage? storage,
  WizardMaps? maps,
}) async {
  final store = ErrandStore(
    preferences: PersonalPreferences(storage: storage ?? WizardStorage()),
    mapServices: maps,
  )..demo('anna');
  await store.initialize();
  return store;
}

void main() {
  testWidgets(
    'legacy review drafts migrate without losing fields and custom scheduling still works',
    (tester) async {
      final store = await wizardStore();
      addTearDown(store.dispose);
      await store.preferences.saveDraft('anna', {
        'step': 2,
        'postId': 'legacy-draft',
        'fields': [
          'Legacy errand',
          'Legacy description',
          'Keep it dry',
          'Pickup',
          'Drop-off',
          'Nasugbu',
          '5',
          '0',
          '40',
        ],
        'deadlineAt': DateTime.now()
            .add(const Duration(hours: 4))
            .toIso8601String(),
      });
      await tester.pumpWidget(wizardApp(store));
      await tester.pumpAndSettle();
      expect(find.textContaining('Step 5 of 5'), findsOneWidget);
      expect(find.text('Legacy errand'), findsOneWidget);
      final schedule = find.byType(WizardReviewSection).at(2);
      await postTap(
        tester,
        find.descendant(of: schedule, matching: find.text('Edit')),
      );
      await postTap(
        tester,
        find.byKey(const ValueKey('post-choice-Choose date & time')),
      );
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await postTap(tester, find.text('OK'));
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await postTap(tester, find.text('OK'));
      await postTap(tester, find.text('Return to review'));
      final saved = store.preferences.draftFor('anna')!;
      expect(saved['wizardVersion'], 2);
      expect(saved['postId'], 'legacy-draft');
      expect(saved['deadline'], 'Choose date & time');
      expect(saved['fields'][2], 'Keep it dry');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'five steps validate, review edits retain data, and only confirmation publishes',
    (tester) async {
      final store = await wizardStore();
      addTearDown(store.dispose);
      store.errands.clear();
      var published = false;
      await tester.pumpWidget(
        wizardApp(store, onPublished: () => published = true),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your saved draft has been restored.'), findsNothing);
      await postTap(tester, find.text('Continue'));
      expect(find.text('Please enter Errand title'), findsOneWidget);
      await postDetails(tester);
      await postTap(tester, find.text('Continue'));
      expect(find.text('Please enter Pickup address'), findsOneWidget);
      await postLocations(tester);
      await postTap(
        tester,
        find.byKey(const ValueKey('post-choice-In 3 days')),
      );
      await postEnter(
        tester,
        'Special instructions (optional)',
        'Keep the parcel dry.',
      );
      await postTap(tester, find.text('Continue'));
      await postEnter(tester, 'Item / purchase budget (₱)', '-1');
      await postTap(tester, find.text('Review errand'));
      expect(find.text('Enter a non-negative budget'), findsOneWidget);
      await postEnter(tester, 'Item / purchase budget (₱)', '0');
      await postTap(tester, find.text('Review errand'));
      expect(find.textContaining('Step 5 of 5'), findsOneWidget);
      final balance = store.wallet.available;
      final entries = store.transactions.length;
      for (var i = 0; i < 4; i++) {
        final section = find.byType(WizardReviewSection).at(i);
        await postTap(
          tester,
          find.descendant(of: section, matching: find.text('Edit')),
        );
        expect(find.textContaining('Step ${i + 1} of 5'), findsOneWidget);
        await postTap(tester, find.text('Return to review'));
        expect(find.textContaining('Step 5 of 5'), findsOneWidget);
      }
      expect(store.errands, isEmpty);
      expect(store.wallet.available, balance);
      expect(store.transactions.length, entries);
      await postTap(tester, find.text('Confirm and post errand'));
      expect(published, isTrue);
      expect(store.errands.single.instructions, 'Keep the parcel dry.');
      expect(
        store.errands.single.deadline.difference(DateTime.now()).inHours,
        greaterThanOrEqualTo(71),
      );
      expect(store.wallet.available, balance - 45);
      expect(store.preferences.draftFor('anna'), isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('save, restore, dismiss, back and discard protect the draft', (
    tester,
  ) async {
    final storage = WizardStorage();
    final store = await wizardStore(storage: storage);
    addTearDown(store.dispose);
    var exits = 0;
    await tester.pumpWidget(wizardApp(store, onExit: () => exits++));
    await tester.pumpAndSettle();
    await postDetails(tester);
    await postEnter(tester, 'Pickup address', 'Saved pickup');
    await postTap(tester, find.text('Save and exit'));
    expect(exits, 1);
    expect(store.preferences.draftFor('anna')!['step'], 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(wizardApp(store, onExit: () => exits++));
    await tester.pumpAndSettle();
    expect(find.text('Saved pickup'), findsOneWidget);
    expect(find.text('Your saved draft has been restored.'), findsOneWidget);
    await postTap(tester, find.byTooltip('Dismiss draft notice'));
    expect(find.text('Your saved draft has been restored.'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Deliver a parcel'), findsOneWidget);
    await postTap(tester, find.text('Discard draft'));
    await postTap(tester, find.text('Keep draft'));
    expect(store.preferences.draftFor('anna'), isNotNull);
    await postTap(tester, find.text('Discard draft'));
    await postTap(
      tester,
      find.widgetWithText(TextButton, 'Discard draft').last,
    );
    expect(exits, 2);
    expect(store.preferences.draftFor('anna'), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(store.preferences.draftFor('anna'), isNull);
  });

  testWidgets('failed draft save keeps the wizard open and can be retried', (
    tester,
  ) async {
    final storage = WizardStorage();
    final store = await wizardStore(storage: storage);
    addTearDown(store.dispose);
    var exits = 0;
    await tester.pumpWidget(wizardApp(store, onExit: () => exits++));
    await tester.pumpAndSettle();
    storage.fail = true;
    await postEnter(tester, 'Errand title', 'Keep my draft');
    await postTap(tester, find.text('Save and exit'));
    expect(exits, 0);
    expect(find.textContaining('Could not save this draft'), findsOneWidget);
    storage.fail = false;
    await postTap(tester, find.text('Save and exit'));
    expect(exits, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'insufficient wallet disables confirmation until funding changes',
    (tester) async {
      final store = await wizardStore();
      addTearDown(store.dispose);
      store.wallet.available = 0;
      await tester.pumpWidget(wizardApp(store));
      await tester.pumpAndSettle();
      await postToReview(tester);
      expect(find.text('You need 45 more CY to post.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm and post errand'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Add funds'), findsOneWidget);
      store.wallet.available = 100;
      store.refresh();
      await tester.pumpAndSettle();
      expect(find.text('55 CY'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm and post errand'),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'pending publication prevents duplicate submits and retains a failed draft for retry',
    (tester) async {
      final store = DelayedPostStore()..demo('anna');
      await store.initialize();
      addTearDown(store.dispose);
      store.errands.clear();
      final before = store.wallet.available;
      await tester.pumpWidget(wizardApp(store));
      await tester.pumpAndSettle();
      await postToReview(tester);
      await tester.tap(find.text('Confirm and post errand'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(store.calls, 1);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Posting…'))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(find.byKey(const ValueKey('post-save-exit')))
            .onPressed,
        isNull,
      );
      expect(store.wallet.available, before);
      store.postCompletion!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Posting could not finish. Try again.'), findsOneWidget);
      expect(store.preferences.draftFor('anna'), isNotNull);
      store.reject = false;
      await tester.tap(find.text('Confirm and post errand'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      store.postCompletion!.complete();
      await tester.pumpAndSettle();
      expect(store.calls, 2);
      expect(store.errands, hasLength(1));
      expect(store.wallet.available, before - 45);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'map search selects pins, automatically routes, retries and allows manual fallback',
    (tester) async {
      tester.view.physicalSize = const Size(375, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final maps = WizardMaps();
      final store = await wizardStore(maps: maps);
      addTearDown(store.dispose);
      await tester.pumpWidget(wizardApp(store));
      await tester.pumpAndSettle();
      await postDetails(tester);
      Future<void> pin(String tooltip, String query) async {
        await postTap(tester, find.byTooltip(tooltip));
        expect(find.byType(MapPointPicker), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Search place or address'),
          query,
        );
        await postTap(tester, find.byTooltip('Search map locations'));
        await postTap(tester, find.widgetWithText(ListTile, query));
        await postTap(tester, find.text('Use this pin'));
      }

      await pin('Choose pickup on map', 'Pickup landmark');
      expect(maps.requests, 0);
      await pin('Choose drop-off on map', 'Destination landmark');
      expect(maps.requests, 1);
      expect(find.text('About 6 min by car'), findsOneWidget);
      expect(store.preferences.draftFor('anna')!['fields'][6], '3.225700');
      maps.response = () async =>
          throw StateError('Route service unavailable.');
      await postTap(tester, find.text('Recalculate route'));
      expect(find.textContaining('Route service unavailable.'), findsOneWidget);
      maps.response = null;
      await postTap(tester, find.text('Retry road route'));
      expect(maps.requests, 3);
      await postEnter(tester, 'Pickup address', 'Manual pickup');
      await postEnter(tester, 'Estimated distance (km)', '7');
      await tester.pumpAndSettle();
      expect(find.text('About 6 min by car'), findsNothing);
      expect(store.preferences.draftFor('anna')!['pickupPoint'], isNull);
      expect(store.preferences.draftFor('anna')!['fields'][6], '7');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'shell hides navigation during posting and returns Home after publication',
    (tester) async {
      final store = await wizardStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(ErrandlyApp(store: store));
      await tester.pumpAndSettle();
      await postTap(tester, find.byKey(const ValueKey('nav-2')));
      expect(find.byType(ErrandlyBottomNavigation), findsNothing);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      await postToReview(tester);
      await postTap(tester, find.text('Confirm and post errand'));
      expect(find.byType(RequesterDashboard), findsOneWidget);
      expect(find.byType(ErrandlyBottomNavigation), findsOneWidget);
      expect(find.text('Deliver a parcel'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final width in [320.0, 375.0, 1440.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'all steps fit $width at ${scale}x text with keyboard-safe actions',
        (tester) async {
          tester.view.physicalSize = Size(width, 812);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = await wizardStore();
          addTearDown(store.dispose);
          await tester.pumpWidget(
            wizardApp(store, scale: scale, keyboard: 260),
          );
          await tester.pumpAndSettle();
          expect(tester.getBottomLeft(find.text('Continue')).dy, lessThan(552));
          await postToReview(tester);
          expect(
            tester.getBottomLeft(find.text('Confirm and post errand')).dy,
            lessThan(552),
          );
          await postTap(tester, find.byKey(const ValueKey('post-back')));
          expect(find.textContaining('Step 4 of 5'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}

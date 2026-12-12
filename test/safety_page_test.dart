import 'dart:async';
import 'dart:convert';

import 'package:errandly/data/errand_api.dart';
import 'package:errandly/models/entities.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/ui/account.dart';
import 'package:errandly/ui/app.dart';
import 'package:errandly/ui/bottom_navigation.dart';
import 'package:errandly/ui/components.dart';
import 'package:errandly/ui/details.dart';
import 'package:errandly/ui/page_widgets.dart';
import 'package:errandly/ui/theme.dart';
import 'package:errandly/ui/web_app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'api_store_test.dart' show stateFor, response;
import 'login_helpers.dart';

Future<void> tapCentered(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Widget safetyApp(ErrandStore store, {bool shell = false, double scale = 1}) =>
    MaterialApp(
      theme: errandlyPageTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: WebAppViewport(child: child!),
      ),
      home: shell
          ? Shell(store: store)
          : Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SafetyPage(store: store),
              ),
            ),
    );

void main() {
  testWidgets('resources expand and collapse, without listing all users', (
    tester,
  ) async {
    final store = ErrandStore()..demo('anna');
    addTearDown(store.dispose);
    await tester.pumpWidget(safetyApp(store));
    await tester.pumpAndSettle();
    expect(find.text('Near or far. Shared trust.'), findsOneWidget);
    expect(find.byType(Avatar), findsNothing);
    expect(find.text('No reports yet'), findsOneWidget);
    final resource = find.text('Local Emergency Support');
    final guidance = find.textContaining('If you are in immediate danger');
    expect(guidance, findsNothing);
    await tapVisible(tester, resource);
    expect(guidance, findsOneWidget);
    expect(find.textContaining('This demo does not configure'), findsNothing);
    await tapVisible(tester, resource);
    expect(guidance, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'search excludes self and blocked users; both changes require confirmation',
    (tester) async {
      final store = ErrandStore()..demo('anna');
      addTearDown(store.dispose);
      await tester.pumpWidget(safetyApp(store));
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('safety-user-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search, 'Anna');
      await tester.pumpAndSettle();
      expect(
        find.text('No eligible users found. Try another name.'),
        findsOneWidget,
      );
      await tester.enterText(search, 'bEn');
      await tester.pumpAndSettle();
      final block = find.byKey(const ValueKey('block-ben'));
      await tapVisible(tester, block);
      expect(find.text('Block Ben Santos?'), findsOneWidget);
      await tapVisible(tester, find.text('Cancel'));
      expect(store.blocked['anna'] ?? {}, isEmpty);
      await tapVisible(tester, block);
      await tapVisible(tester, find.text('Block user'));
      expect(store.blocked['anna'], contains('ben'));
      expect(block, findsNothing);
      final unblock = find.byKey(const ValueKey('unblock-ben'));
      expect(unblock, findsOneWidget);
      await tapVisible(tester, unblock);
      await tapVisible(tester, find.text('Cancel'));
      expect(store.blocked['anna'], contains('ben'));
      await tapVisible(tester, unblock);
      await tapVisible(tester, find.text('Unblock user'));
      expect(store.blocked['anna'], isNot(contains('ben')));
      expect(block, findsOneWidget);
      expect(unblock, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'API block shows saving and errors, retries, and persists unblock through the API',
    (tester) async {
      final requests = <Map<String, dynamic>>[];
      final pending = Completer<http.Response>();
      final blocked = <String>[];
      var fail = true;
      final client = MockClient((request) async {
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        if (data['action'] == 'block') {
          requests.add(data);
          if (fail) return pending.future;
          blocked.contains('ben') ? blocked.clear() : blocked.add('ben');
        }
        return response({
          'token': 'a' * 64,
          'state': {
            ...stateFor('anna'),
            'blocked': [...blocked],
          },
        });
      });
      final store = ErrandStore.mysql(
        ErrandApi(url: 'http://localhost/safety-test', client: client),
      );
      addTearDown(store.dispose);
      await store.demo('anna');
      await tester.pumpWidget(safetyApp(store));
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('safety-user-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search, 'Ben');
      await tester.pumpAndSettle();
      final block = find.byKey(const ValueKey('block-ben'));
      await tapVisible(tester, block);
      expect(requests, isEmpty);
      await tester.tap(find.text('Block user'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(requests.single['targetId'], 'ben');
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.widget<TextButton>(block).onPressed, isNull);
      pending.complete(
        response({'error': 'Blocking is temporarily unavailable.'}, 503),
      );
      await tester.pumpAndSettle();
      expect(find.text('Blocking is temporarily unavailable.'), findsOneWidget);
      expect(store.blocked['anna'] ?? {}, isEmpty);
      fail = false;
      await tapVisible(tester, block);
      await tapVisible(tester, find.text('Block user'));
      expect(store.blocked['anna'], contains('ben'));
      expect(find.text('Blocking is temporarily unavailable.'), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('unblock-ben')));
      await tapVisible(tester, find.text('Unblock user'));
      expect(store.blocked['anna'], isEmpty);
      expect(requests.length, 3);
      expect(requests.every((request) => request['targetId'] == 'ben'), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'existing report form submits real store data and report history stays private',
    (tester) async {
      final store = ErrandStore()..demo('anna');
      addTearDown(store.dispose);
      store.reports.add(
        Report(
          'ben',
          'Private report',
          'Do not show another account’s report.',
        ),
      );
      await tester.pumpWidget(safetyApp(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Report a user / problem'));
      expect(find.byType(ReportForm), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Describe the problem'),
        'An issue with my purchase.',
      );
      await tapVisible(tester, find.text('Submit Report'));
      expect(store.reports.last.description, 'An issue with my purchase.');
      expect(find.text('No reports yet'), findsNothing);
      expect(find.text('Private report'), findsNothing);
      expect(find.text('Wrong item purchased'), findsOneWidget);
      expect(find.byType(StatusPill), findsOneWidget);
      await tapVisible(tester, find.text('Wrong item purchased'));
      expect(find.text('An issue with my purchase.'), findsOneWidget);
      await tapVisible(tester, find.text('Simulate support review'));
      expect(store.reports.last.status, 'Under Review');
      expect(find.text('Under Review'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'report submission disables repeat taps and preserves input after an API error',
    (tester) async {
      final pending = Completer<http.Response>();
      final reports = <Map<String, dynamic>>[];
      var submissions = 0;
      final store = ErrandStore.mysql(
        ErrandApi(
          url: 'http://localhost/safety-report-test',
          client: MockClient((request) async {
            final data = jsonDecode(request.body) as Map<String, dynamic>;
            if (data['action'] == 'report') {
              submissions++;
              if (submissions == 1) return pending.future;
              reports.add({
                'id': 'saved-report',
                'userId': 'anna',
                'reason': data['reason'],
                'description': data['description'],
                'errandId': data['errandId'],
                'evidence': data['evidence'],
                'status': 'Submitted',
              });
            }
            return response({
              'token': 'b' * 64,
              'state': {
                ...stateFor('anna'),
                'reports': [...reports],
              },
            });
          }),
        ),
      );
      addTearDown(store.dispose);
      await store.demo('anna');
      await tester.pumpWidget(safetyApp(store));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Report a user / problem'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Describe the problem'),
        'Please investigate this payment.',
      );
      final submit = find.widgetWithText(FilledButton, 'Submit Report');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(submissions, 1);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Submitting…'),
            )
            .onPressed,
        isNull,
      );
      pending.complete(
        response({'error': 'Reports are temporarily unavailable.'}, 503),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReportForm), findsOneWidget);
      expect(find.text('Please investigate this payment.'), findsOneWidget);
      expect(find.text('Reports are temporarily unavailable.'), findsOneWidget);
      await tapVisible(tester, submit);
      expect(submissions, 2);
      expect(find.byType(ReportForm), findsNothing);
      expect(store.reports.single.id, 'saved-report');
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 700),
    const Size(375, 812),
    const Size(640, 320),
    const Size(1440, 900),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Safety Center fits $size with ${scale}x text and clears bottom navigation',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = ErrandStore()..demo('anna');
          addTearDown(store.dispose);
          store.blocked['anna'] = {'ben'};
          store.reports.add(
            Report(
              'anna',
              'Harassment / Inappropriate behavior',
              'Please review the conversation.',
            ),
          );
          await tester.pumpWidget(safetyApp(store, shell: true, scale: scale));
          await tester.pumpAndSettle();
          await tapVisible(tester, find.byKey(const ValueKey('nav-4')));
          await tapVisible(
            tester,
            find.byKey(const ValueKey('profile-Safety center')),
          );
          expect(find.byType(SafetyPage), findsOneWidget);
          final header = tester
              .getTopLeft(find.byKey(const ValueKey('section-page-header')))
              .dy;
          for (final title in [
            'Verified Users',
            'Transaction Records',
            'Community Guidelines',
            'Local Emergency Support',
          ]) {
            final expander = find.descendant(
              of: find.byKey(ValueKey('safety-resource-$title')),
              matching: find.byIcon(Icons.expand_more),
            );
            await tapCentered(tester, expander);
            expect(tester.takeException(), isNull, reason: title);
          }
          await tapCentered(tester, find.byKey(const ValueKey('unblock-ben')));
          expect(tester.takeException(), isNull, reason: 'confirmation dialog');
          await tapVisible(tester, find.text('Cancel'));
          await tapCentered(
            tester,
            find.text('Harassment / Inappropriate behavior'),
          );
          final last = find.text(
            'Support status is simulated. Resolution does not automatically move funds.',
          );
          final pageScroll = tester
              .widget<SingleChildScrollView>(
                find
                    .descendant(
                      of: find.byType(Shell),
                      matching: find.byType(SingleChildScrollView),
                    )
                    .first,
              )
              .controller!;
          pageScroll.jumpTo(pageScroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(
            tester.getBottomRight(last).dy,
            lessThan(
              tester.getTopLeft(find.byType(ErrandlyBottomNavigation)).dy,
            ),
          );
          expect(
            tester
                .getTopLeft(find.byKey(const ValueKey('section-page-header')))
                .dy,
            header,
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}

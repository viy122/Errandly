import 'dart:async';
import 'dart:convert';

import 'package:errandly/data/browser_session.dart';
import 'package:errandly/data/errand_api.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('offline logout clears local session and browsing location', () async {
    final api = ErrandApi(
      url: 'http://localhost/api',
      client: MockClient((_) async {
        throw http.ClientException('Offline');
      }),
    )..token = 'account-session';
    final store = ErrandStore.mysql(api)..currentId = 'anna';
    addTearDown(store.dispose);
    await store.logout();
    expect(api.token, isNull);
    expect(store.currentId, isNull);
    expect(store.connectionError, contains('Signed out on this browser'));
    expect(store.busy, isFalse);
  });
  test('restart restores login; tabs keep accounts; logout does not switch account', () {
    String? device, annaTab, benTab;
    final anna = BrowserSession(
      readTab: () => annaTab,
      writeTab: (v) => annaTab = v,
      readDevice: () => device,
      writeDevice: (v) => device = v,
    );
    final ben = BrowserSession(
      readTab: () => benTab,
      writeTab: (v) => benTab = v,
      readDevice: () => device,
      writeDevice: (v) => device = v,
    );
    anna.save('anna-token');
    annaTab = null; // Fresh browser session, device storage remains.
    expect(anna.read(), 'anna-token');
    ben.save('ben-token');
    expect(anna.read(), 'anna-token');
    expect(ben.read(), 'ben-token');
    anna.save(null);
    expect(anna.read(), isNull);
    expect(device, 'ben-token');
    ben.save(null);
    expect(device, isNull);
    expect(ben.read(), isNull);
  });

  test(
    'blocked device storage still permits current-tab sign in and logout',
    () {
      String? tab;
      final session = BrowserSession(
        readTab: () => tab,
        writeTab: (v) => tab = v,
        readDevice: () => throw StateError('Blocked'),
        writeDevice: (_) => throw StateError('Blocked'),
      );
      session.save('token');
      expect(session.read(), 'token');
      session.save(null);
      expect(session.read(), isNull);
    },
  );

  test('lost response retry reuses request reference; intentional repeat gets a new one', () async {
    final ids = <String>[];
    final api = ErrandApi(
      url: 'http://localhost/api',
      client: MockClient((request) async {
        ids.add(jsonDecode(request.body)['requestId'] as String);
        if (ids.length == 1) {
          throw http.ClientException('Response lost after commit');
        }
        return http.Response('{"ok":true}', 200);
      }),
    )..token = 'account-session';
    addTearDown(api.close);
    await expectLater(
      api.call('topUp', {'pesos': 100}),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('will not be applied twice'),
        ),
      ),
    );
    await api.call('topUp', {'pesos': 100});
    await api.call('topUp', {'pesos': 100});
    expect(ids[0], ids[1]);
    expect(ids[2], isNot(ids[1]));
  });

  test('double tap cannot send a second in-flight mutation', () async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final api = ErrandApi(
      url: 'http://localhost/api',
      client: MockClient((_) {
        calls++;
        return pending.future;
      }),
    )..token = 'account-session';
    addTearDown(api.close);
    final first = api.call('topUp', {'pesos': 100});
    await expectLater(api.call('topUp', {'pesos': 100}), throwsStateError);
    pending.complete(http.Response('{"ok":true}', 200));
    await first;
    expect(calls, 1);
  });

  test('expired session is cleared on mutation; server errors preserve retry reference', () async {
    var status = 503;
    final ids = <String>[];
    final api = ErrandApi(
      url: 'http://localhost/api',
      client: MockClient((request) async {
        ids.add(jsonDecode(request.body)['requestId'] as String);
        return http.Response('{"error":"Service unavailable"}', status);
      }),
    )..token = 'account-session';
    addTearDown(api.close);
    await expectLater(
      api.call('advance', {'errandId': 'test'}),
      throwsStateError,
    );
    status = 401;
    await expectLater(
      api.call('advance', {'errandId': 'test'}),
      throwsStateError,
    );
    expect(ids[0], ids[1]);
    expect(api.token, isNull);
  });
}

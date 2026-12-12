import 'dart:async';
import 'dart:convert';

import 'package:errandly/data/errand_api.dart';
import 'package:errandly/data/session_persistence.dart';
import 'package:errandly/state/errand_store.dart';
import 'package:errandly/models/proof_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'api_store_test.dart' show stateFor;

class MemorySession implements SessionPersistence {
  String? value;
  bool failWrite = false;
  int writes = 0;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String data) async {
    if (failWrite) throw StateError('Storage unavailable');
    writes++;
    value = data;
  }
}

const endpoint = 'https://example.invalid/api/index.php';
http.Response ok(Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), 200);

void main() {
  test('fresh app restores session before state and does not rewrite storage on polling', () async {
    final storage = MemorySession();
    final first = ErrandApi(
      url: endpoint,
      persistence: storage,
      client: MockClient((_) async => ok({'token': 'anna-token'})),
    );
    await first.call('login', {'email': 'anna@example.invalid'});
    first.close();
    final requests = <String>[];
    final next = ErrandApi(
      url: endpoint,
      persistence: storage,
      client: MockClient((r) async {
        final action = jsonDecode(r.body)['action'] as String;
        requests.add(action);
        expect(r.headers['Authorization'], 'Bearer anna-token');
        return action == 'health'
            ? ok({'demo': true})
            : ok({'state': stateFor('anna')});
      }),
    );
    final store = ErrandStore.mysql(next);
    addTearDown(store.dispose);
    await store.initialize();
    expect(store.currentId, 'anna');
    expect(requests, ['health', 'state']);
    final before = storage.writes;
    await store.reload();
    expect(storage.writes, before);
  });
  test(
    'lost mutation response survives process restart with the same request ID',
    () async {
      final storage = MemorySession();
      String? requestId;
      final first = ErrandApi(
        url: endpoint,
        persistence: storage,
        client: MockClient((r) async {
          final body = jsonDecode(r.body);
          if (body['action'] == 'login') return ok({'token': 'anna-token'});
          requestId = body['requestId'];
          expect(jsonDecode(storage.value!)['pending'], isNotEmpty);
          throw http.ClientException('Response lost');
        }),
      );
      await first.call('login');
      await expectLater(first.call('topUp', {'pesos': 100}), throwsStateError);
      first.close();
      final next = ErrandApi(
        url: endpoint,
        persistence: storage,
        client: MockClient((r) async {
          expect(jsonDecode(r.body)['requestId'], requestId);
          expect(r.headers['Authorization'], 'Bearer anna-token');
          return ok({});
        }),
      );
      addTearDown(next.close);
      await next.call('topUp', {'pesos': 100});
      expect(jsonDecode(storage.value!)['pending'], isEmpty);
    },
  );
  test(
    'offline logout is persisted and cannot restore old credentials',
    () async {
      final storage = MemorySession()
        ..value = jsonEncode({
          'endpoint': endpoint,
          'token': 'old',
          'pending': {},
        });
      final api = ErrandApi(
        url: endpoint,
        persistence: storage,
        client: MockClient((_) async => throw http.ClientException('Offline')),
      );
      await api.restoreSession();
      final store = ErrandStore.mysql(api)..currentId = 'anna';
      addTearDown(store.dispose);
      await store.logout();
      final next = ErrandApi(url: endpoint, persistence: storage);
      addTearDown(next.close);
      await next.restoreSession();
      expect(next.token, isNull);
      expect(jsonDecode(storage.value!)['pending'], isEmpty);
    },
  );
  test(
    'expired sessions are cleared for API, upload and private image requests',
    () async {
      for (final operation in ['state', 'upload', 'image']) {
        final storage = MemorySession()
          ..value = jsonEncode({
            'endpoint': endpoint,
            'token': 'expired',
            'pending': {},
          });
        final api = ErrandApi(
          url: endpoint,
          persistence: storage,
          client: MockClient(
            (_) async => http.Response('{"error":"Session expired"}', 401),
          ),
        );
        final future = switch (operation) {
          'upload' => api.upload('deliveryProof', {
            'errandId': 'x',
          }, <String, SelectedProof>{}),
          'image' => api.proofBytes('x'),
          _ => api.call('state'),
        };
        await expectLater(future, throwsStateError);
        expect(api.token, isNull);
        expect(jsonDecode(storage.value!)['token'], isNull);
        api.close();
      }
    },
  );
  test(
    'late login cannot restore a session cleared during the request',
    () async {
      final response = Completer<http.Response>();
      final sent = Completer<void>();
      final storage = MemorySession();
      final api = ErrandApi(
        url: endpoint,
        persistence: storage,
        client: MockClient((_) {
          sent.complete();
          return response.future;
        }),
      );
      addTearDown(api.close);
      final call = api.call('login');
      final check = expectLater(call, throwsStateError);
      await sent.future;
      api.clearSession();
      response.complete(ok({'token': 'late'}));
      await check;
      await api.flushSession();
      expect(api.token, isNull);
      expect(jsonDecode(storage.value!)['token'], isNull);
    },
  );
  test(
    'storage failure keeps a successful login usable with an explicit warning',
    () async {
      final storage = MemorySession()..failWrite = true;
      final api = ErrandApi(
        url: endpoint,
        persistence: storage,
        client: MockClient((_) async => ok({'token': 'new'})),
      );
      addTearDown(api.close);
      await api.call('login');
      expect(api.token, 'new');
      expect(api.storageWarning, isNotNull);
    },
  );
  test('another server cannot inherit saved credentials', () async {
    final storage = MemorySession()
      ..value = jsonEncode({
        'endpoint': 'https://other.invalid/api',
        'token': 'other',
        'pending': {},
      });
    final api = ErrandApi(url: endpoint, persistence: storage);
    addTearDown(api.close);
    await api.restoreSession();
    expect(api.token, isNull);
  });
}

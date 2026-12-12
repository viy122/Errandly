import 'dart:async';

import 'package:flutter/material.dart';

import 'data/errand_api.dart';
import 'data/device_session_stub.dart'
    if (dart.library.io) 'data/device_session.dart';
import 'state/errand_store.dart';
import 'ui/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const demoOnly = bool.fromEnvironment('DEMO_ONLY');
  const endpoint = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1/errandly/api/index.php',
  );
  final store = demoOnly
      ? ErrandStore()
      : ErrandStore.mysql(
          ErrandApi(url: endpoint, persistence: deviceSession(endpoint)),
        );
  runApp(ErrandlyApp(store: store, showIntro: true));
  unawaited(store.initialize());
}

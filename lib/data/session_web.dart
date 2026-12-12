import 'package:web/web.dart' as web;

import 'browser_session.dart';

const _key = 'errandly_session';
final _session = BrowserSession(
  readTab: () => web.window.sessionStorage.getItem(_key),
  writeTab: (value) => _write(web.window.sessionStorage, _key, value),
  readDevice: () => web.window.localStorage.getItem(_key),
  writeDevice: (value) => _write(web.window.localStorage, _key, value),
);
void _write(web.Storage storage, String key, String? value) {
  if (value == null) {
    storage.removeItem(key);
  } else {
    storage.setItem(key, value);
  }
}

String? readSession() => _session.read();
void saveSession(String? token) => _session.save(token);
String? readPending() {
  try {
    return web.window.sessionStorage.getItem('errandly_pending');
  } catch (_) {
    return null;
  }
}

void savePending(String value) {
  try {
    web.window.sessionStorage.setItem('errandly_pending', value);
  } catch (_) {
    /* In-memory retry protection still applies. */
  }
}

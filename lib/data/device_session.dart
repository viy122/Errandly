import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session_persistence.dart';

SessionPersistence deviceSession(String endpoint) =>
    SecureDeviceSession(endpoint);

class SecureDeviceSession implements SessionPersistence {
  SecureDeviceSession(String endpoint)
    : key = 'errandly_session_v1_${Uri.encodeComponent(endpoint)}';
  final String key;
  static const storage = FlutterSecureStorage();
  @override
  Future<String?> read() => storage.read(key: key);
  @override
  Future<void> write(String value) => storage.write(key: key, value: value);
}

/// Opaque encrypted document. Namespaced per API endpoint by its implementation.
abstract interface class SessionPersistence {
  Future<String?> read();
  Future<void> write(String value);
}

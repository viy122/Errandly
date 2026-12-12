/// Independent tab sessions with a remembered login across browser restarts.
/// Stores bearer tokens only, never passwords.
class BrowserSession {
  BrowserSession({
    required this.readTab,
    required this.writeTab,
    required this.readDevice,
    required this.writeDevice,
  });
  final String? Function() readTab, readDevice;
  final void Function(String?) writeTab, writeDevice;
  String? read() {
    String? token;
    try {
      token = readTab();
    } catch (_) {}
    if (token == null) {
      try {
        token = readDevice();
      } catch (_) {}
    }
    if (token != null) {
      try {
        writeTab(token);
      } catch (_) {}
    }
    return token == '' ? null : token;
  }

  void save(String? token) {
    if (token == null) {
      String? previous;
      try {
        previous = readTab();
      } catch (_) {}
      try {
        if (previous != null && readDevice() == previous) writeDevice(null);
      } catch (_) {}
    } else {
      try {
        writeDevice(token);
      } catch (_) {}
    }
    try {
      writeTab(token ?? '');
    } catch (_) {}
  }
}

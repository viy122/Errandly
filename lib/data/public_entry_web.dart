import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'public_entry_location.dart';

/// Respect both hash links and paths relative to the deployed base href.
bool isPublicEntry() {
  final location = Uri.parse(web.window.location.href);
  final base = Uri.parse(web.document.baseURI);
  final route = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  return publicEntryMatches(location, base, route);
}

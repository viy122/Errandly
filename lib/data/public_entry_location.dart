/// Only the deployment's entry document qualifies; never intercept a deep link.
bool publicEntryMatches(Uri location, Uri base, String route) {
  final basePath = base.path.endsWith('/') ? base.path : '${base.path}/';
  final relative = location.path.startsWith(basePath)
      ? location.path.substring(basePath.length)
      : location.path;
  return (relative.isEmpty || relative == 'index.html') &&
      (location.fragment.isEmpty || location.fragment == '/') &&
      route == '/';
}

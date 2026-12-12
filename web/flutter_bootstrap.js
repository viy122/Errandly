{{flutter_js}}
{{flutter_build_config}}

// New Flutter releases use a constant retiring-worker script, so its version
// no longer identifies the application bundle. Keep local previews fresh.
const workerVersion = {{flutter_service_worker_version}};
const localPreview = ['localhost', '127.0.0.1', '[::1]'].includes(location.hostname);
const errandlyBuild = localPreview ? Date.now().toString(36) : workerVersion;
for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath && errandlyBuild) {
    build.mainJsPath += `?errandly_build=${encodeURIComponent(errandlyBuild)}`;
  }
}
_flutter.loader.load({
  // Keep local rehearsals independent of the CanvasKit CDN.
  ...(localPreview ? {config: {canvasKitBaseUrl: new URL('canvaskit/', document.baseURI).href}} : {}),
  serviceWorkerSettings: {serviceWorkerVersion: workerVersion}
});

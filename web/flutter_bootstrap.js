{{flutter_js}}
{{flutter_build_config}}

// Every browser uses the same drawing engine, so the offline copy that
// tool/make_service_worker.dart prepares is always the right one.
_flutter.loader.load({ config: { canvasKitVariant: 'full' } });

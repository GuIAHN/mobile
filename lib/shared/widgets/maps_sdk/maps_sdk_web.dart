import 'dart:js_interop';

@JS('guiaLoadGoogleMaps')
external JSPromise<JSAny?> _loadGoogleMaps(JSString apiKey);

@JS('guiaAddMapsErrorListener')
external void _addErrorListener(JSFunction listener);

@JS('guiaRemoveMapsErrorListener')
external void _removeErrorListener(JSFunction listener);

void Function() listenForGoogleMapsErrors(void Function() onError) {
  final listener = onError.toJS;
  try {
    _addErrorListener(listener);
  } catch (_) {
    // A missing loader is reported by ensureGoogleMapsReady instead.
    return () {};
  }
  return () => _removeErrorListener(listener);
}

Future<void> ensureGoogleMapsReady() async {
  const apiKey = String.fromEnvironment('GOOGLE_MAPS_WEB_API_KEY');
  await _loadGoogleMaps(apiKey.toJS).toDart;
}

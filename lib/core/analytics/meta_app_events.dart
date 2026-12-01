import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum MetaAppEventsMode { disabled, diagnostic, production }

/// Starts the native Meta install/first-open integration after the first frame.
class MetaAppEvents {
  MetaAppEvents._();

  static const _testEnabled = bool.fromEnvironment('META_APP_EVENTS_TEST');
  static const _productionEnabled =
      bool.fromEnvironment('META_APP_EVENTS_PROD');
  static const _testAppId = String.fromEnvironment(
    'META_APP_ID',
    defaultValue: '1478798180883312',
  );
  static const _testClientToken =
      String.fromEnvironment('META_APP_CLIENT_TOKEN');
  static const _channel = MethodChannel(
    'com.guiahn.automotriz/meta_app_events_test',
  );

  static Future<void> start() => startForMode(
        mode: modeFor(
          testEnabled: _testEnabled,
          productionEnabled: _productionEnabled,
          isDebug: kDebugMode,
          isRelease: kReleaseMode,
          isWeb: kIsWeb,
          platform: defaultTargetPlatform,
        ),
        testAppId: _testAppId,
        testClientToken: _testClientToken,
      );

  @visibleForTesting
  static Future<void> startForMode({
    required MetaAppEventsMode mode,
    String testAppId = '',
    String testClientToken = '',
  }) async {
    if (mode == MetaAppEventsMode.disabled) return;

    Map<String, String>? arguments;
    if (mode == MetaAppEventsMode.diagnostic) {
      final appId = testAppId.trim();
      if (!RegExp(r'^[0-9]+$').hasMatch(appId)) {
        _diagnosticLog('META_APP_ID debe ser numérico.');
        return;
      }
      final token = testClientToken.trim();
      if (token.isEmpty) {
        _diagnosticLog('Falta META_APP_CLIENT_TOKEN para la prueba.');
        return;
      }
      arguments = {'appId': appId, 'clientToken': token};
    }

    try {
      // Release only uses the app ID and token provided by the native build.
      final started = await _channel.invokeMethod<bool>('start', arguments);
      if (started != true) _diagnosticLog('El SDK no se inició.');
    } on PlatformException {
      _diagnosticLog('Falló la inicialización del SDK.');
    } on MissingPluginException {
      _diagnosticLog('No se encontró la integración nativa.');
    }
  }

  static void _diagnosticLog(String message) {
    if (kDebugMode) debugPrint('[Meta App Events] $message');
  }

  @visibleForTesting
  static MetaAppEventsMode modeFor({
    required bool testEnabled,
    required bool productionEnabled,
    required bool isDebug,
    required bool isRelease,
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    if (isWeb ||
        (platform != TargetPlatform.android &&
            platform != TargetPlatform.iOS)) {
      return MetaAppEventsMode.disabled;
    }
    if (isRelease && productionEnabled) return MetaAppEventsMode.production;
    if (isDebug && testEnabled) return MetaAppEventsMode.diagnostic;
    return MetaAppEventsMode.disabled;
  }
}

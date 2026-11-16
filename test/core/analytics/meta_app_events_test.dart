import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/analytics/meta_app_events.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.guiahn.automotriz/meta_app_events_test');
  final messenger = binding.defaultBinaryMessenger;

  test('mobile debug and release have separate explicit opt-ins', () {
    for (final platform in TargetPlatform.values) {
      final isMobile =
          platform == TargetPlatform.android || platform == TargetPlatform.iOS;
      for (final web in [false, true]) {
        for (final testEnabled in [false, true]) {
          for (final productionEnabled in [false, true]) {
            for (final build in ['debug', 'profile', 'release']) {
              final mode = MetaAppEvents.modeFor(
                isDebug: build == 'debug',
                isRelease: build == 'release',
                isWeb: web,
                platform: platform,
                testEnabled: testEnabled,
                productionEnabled: productionEnabled,
              );
              expect(
                mode,
                !web && isMobile && build == 'release' && productionEnabled
                    ? MetaAppEventsMode.production
                    : !web && isMobile && build == 'debug' && testEnabled
                        ? MetaAppEventsMode.diagnostic
                        : MetaAppEventsMode.disabled,
                reason: '$platform $build web=$web test=$testEnabled '
                    'production=$productionEnabled',
              );
            }
          }
        }
      }
    }
  });

  group('native bridge', () {
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
    });

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('release never forwards debug credentials', () async {
      await MetaAppEvents.startForMode(
        mode: MetaAppEventsMode.production,
        testAppId: '123',
        testClientToken: 'debug-token',
      );

      expect(calls.single.method, 'start');
      expect(calls.single.arguments, isNull);
    });

    test('diagnostic mode sends only valid explicit configuration', () async {
      await MetaAppEvents.startForMode(
        mode: MetaAppEventsMode.diagnostic,
        testAppId: 'not-an-id',
        testClientToken: 'debug-token',
      );
      await MetaAppEvents.startForMode(
        mode: MetaAppEventsMode.diagnostic,
        testAppId: '123',
      );
      expect(calls, isEmpty);

      await MetaAppEvents.startForMode(
        mode: MetaAppEventsMode.diagnostic,
        testAppId: ' 123 ',
        testClientToken: ' debug-token ',
      );
      expect(calls.single.arguments,
          {'appId': '123', 'clientToken': 'debug-token'});
    });

    test('disabled mode never calls native code', () async {
      await MetaAppEvents.startForMode(mode: MetaAppEventsMode.disabled);
      expect(calls, isEmpty);
    });

    test('missing channel or native failure cannot block launch', () async {
      messenger.setMockMethodCallHandler(channel, null);
      await MetaAppEvents.startForMode(mode: MetaAppEventsMode.production);

      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'unavailable');
      });
      await MetaAppEvents.startForMode(mode: MetaAppEventsMode.production);
    });
  });
}

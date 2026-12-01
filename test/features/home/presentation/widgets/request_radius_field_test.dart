import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/theme/app_colors.dart';
import 'package:guiautomotriz_mobile/features/home/domain/entities/search_request_radius.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/widgets/request_radius_field.dart';
import 'sprint1_accessibility_test.dart' show loadQaFonts, capture;
import 'package:guiautomotriz_mobile/features/home/presentation/widgets/spare_part_wizard/spare_part_wizard_page.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photos_controller.dart';
import 'package:guiautomotriz_mobile/shared/location/domain/entities/request_location_selection.dart';

void main() {
  setUpAll(loadQaFonts);
  test('accepts every supported integer without truncating invalid input', () {
    for (final value in ['5', '501', '2000']) {
      expect(SearchRequestRadius.parse(value), int.parse(value));
    }
    for (final value in [
      '',
      '4',
      '2001',
      '20000',
      '5.5',
      '12,5',
      '-5',
      'abc'
    ]) {
      expect(SearchRequestRadius.parse(value), isNull, reason: value);
    }
  });

  for (final width in [320.0, 430.0]) {
    for (final state in ['loading', 'error', 'empty', 'data']) {
      testWidgets(
          'publication radius stays editable with $state location at $width',
          (tester) async {
        // Native map rendering is outside this form test; keep its platform
        // channels available while checking the surrounding controls.
        final mapChannels = <MethodChannel>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform_views,
            (call) async {
          final args = call.arguments as Map;
          if (call.method == 'create') {
            final channel =
                MethodChannel('plugins.flutter.io/google_maps_${args['id']}');
            mapChannels.add(channel);
            // Keep the native surface pending; this suite tests the Flutter
            // form, not Google Maps controller operations.
            messenger.setMockMethodCallHandler(
                channel,
                (call) async => call.method == 'map#waitForMap'
                    ? Completer<void>().future
                    : null);
            return 0;
          }
          if (call.method == 'resize') {
            return {'width': args['width'], 'height': args['height']};
          }
          return null;
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(
              SystemChannels.platform_views, null);
          for (final channel in mapChannels) {
            messenger.setMockMethodCallHandler(channel, null);
          }
        });
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 932);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final radius = TextEditingController(text: '2000');
        final details = TextEditingController(text: 'Con sensor');
        final photos = RequestPhotosController((_) async => 'photo');
        addTearDown(radius.dispose);
        addTearDown(details.dispose);
        addTearDown(photos.dispose);
        final captureKey = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
            key: captureKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: MediaQuery(
                data: MediaQueryData(
                    size: Size(width, 932),
                    textScaler: const TextScaler.linear(2),
                    disableAnimations: true,
                    padding: const EdgeInsets.only(top: 44, bottom: 34)),
                child: Scaffold(
                    backgroundColor: AppColors.background,
                    body: SafeArea(
                      child: SparePartWizardStep3(
                          detailsController: details,
                          radiusController: radius,
                          photosController: photos,
                          isLocatingLocation: state == 'loading',
                          locationError: state == 'error'
                              ? 'No pudimos obtener tu ubicación'
                              : null,
                          requestLocation: state == 'data'
                              ? const RequestLocationSelection(
                                  latitude: 10.48,
                                  longitude: -66.90,
                                  label: 'Caracas',
                                  source: RequestLocationSource.mapTap)
                              : null,
                          onLocationTap: () {}),
                    )),
              ),
            )));
        await tester.pump();
        final field = find.byKey(const Key('request-radius'));
        await tester.ensureVisible(field);
        await tester.pump();
        await capture(
            tester, captureKey, 'publication-$state-${width.toInt()}');
        await tester.enterText(field, '500');
        await tester.pump();
        expect(radius.text, '500');
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final size in [
    const Size(320, 640),
    const Size(430, 932),
    const Size(640, 320)
  ]) {
    for (final scale in [1.0, 3.0]) {
      testWidgets('radius field supports $size with text scale $scale',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller =
            TextEditingController(text: '${SearchRequestRadius.defaultKm}');
        final captureKey = GlobalKey();
        addTearDown(controller.dispose);
        await tester.pumpWidget(RepaintBoundary(
            key: captureKey,
            child: MaterialApp(
                debugShowCheckedModeBanner: false,
                home: MediaQuery(
                  data: MediaQueryData(
                      size: size,
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true,
                      padding: const EdgeInsets.only(top: 24, bottom: 34)),
                  child: Scaffold(
                      backgroundColor: AppColors.background,
                      body: SafeArea(
                        child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: RequestRadiusField(controller: controller)),
                      )),
                ))));
        await tester.pumpAndSettle();
        final field = find.byKey(const Key('request-radius'));
        expect(controller.text, '2000');
        expect(
            tester.getSize(find.byType(EditableText)).height, greaterThan(0));
        expect(tester.getSize(field).height, greaterThanOrEqualTo(48));
        expect(find.bySemanticsLabel(RegExp('Radio de búsqueda en kilómetros')),
            findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await capture(tester, captureKey,
            'radius-${size.width.toInt()}-${size.height.toInt()}-${scale.toInt()}x');
        for (final invalid in ['4', '2001', '12.5', '']) {
          await tester.ensureVisible(field);
          await tester.enterText(field, invalid);
          await tester.pump();
          expect(find.text('Ingresa un número entero entre 5 y 2000 km.'),
              findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        await tester.enterText(field, '5');
        await tester.pump();
        expect(find.text('Ingresa un número entero entre 5 y 2000 km.'),
            findsNothing);
      }, semanticsEnabled: true);
    }
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:guiautomotriz_mobile/core/theme/app_colors.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/widgets/request_search_area.dart';
import 'package:guiautomotriz_mobile/shared/location/domain/entities/request_location_selection.dart';
import 'package:guiautomotriz_mobile/shared/widgets/guia_google_map.dart';
import 'package:mocktail/mocktail.dart';

import 'sprint1_accessibility_test.dart' show loadQaFonts, capture;

class _MapController extends Mock implements google.GoogleMapController {}

const _selection = RequestLocationSelection(
  latitude: 10.4806,
  longitude: -66.9036,
  label: 'Sabana Grande, Caracas',
  source: RequestLocationSource.mapTap,
);

Finder stepButton(String label) => find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == label);

void main() {
  final channels = <MethodChannel>[];
  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views,
        (call) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        final channel =
            MethodChannel('plugins.flutter.io/google_maps_${args['id']}');
        channels.add(channel);
        messenger.setMockMethodCallHandler(
            channel,
            (call) async => call.method == 'map#waitForMap'
                ? Completer<void>().future
                : null);
        return 0;
      }
      if (call.method == 'resize') {
        final args = call.arguments as Map;
        return {'width': args['width'], 'height': args['height']};
      }
      return null;
    });
  });
  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    channels.clear();
  });
  setUpAll(() async {
    await loadQaFonts();
    registerFallbackValue(google.CameraUpdate.zoomIn());
  });

  testWidgets('buttons, number and slider update geographic coverage together',
      (tester) async {
    final radius = TextEditingController(text: '50');
    addTearDown(radius.dispose);
    var locationTaps = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: SingleChildScrollView(
          child: RequestSearchArea(
        controller: radius,
        selection: _selection,
        onLocationTap: () => locationTaps++,
      )),
    )));
    GuiaGoogleMap map() => tester.widget(find.byType(GuiaGoogleMap));
    expect(map().circles.single.radius, 50000);
    expect(map().circles.single.center, const google.LatLng(10.4806, -66.9036));
    expect(map().circles.single.fillColor.a, closeTo(0.18, 0.01));
    final zoom = map().initialZoom;
    await tester.tap(stepButton('Ampliar radio en 1 kilómetro'));
    await tester.pump();
    expect(radius.text, '51');
    expect(map().circles.single.radius, 51000);
    expect(map().initialZoom, zoom,
        reason: 'The circle must visibly grow at a stable scale');
    await tester.tap(stepButton('Reducir radio en 1 kilómetro'));
    await tester.pump();
    expect(radius.text, '50');
    final field = find.byKey(const Key('request-radius'));
    await tester.enterText(field, '5');
    await tester.pump();
    expect(map().circles.single.radius, 5000);
    expect(
        tester
            .widget<IconButton>(stepButton('Reducir radio en 1 kilómetro'))
            .onPressed,
        isNull);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(2000);
    await tester.pump();
    expect(radius.text, '2000');
    expect(map().circles.single.radius, 2000000);
    expect(
        tester
            .widget<IconButton>(stepButton('Ampliar radio en 1 kilómetro'))
            .onPressed,
        isNull);
    await tester.enterText(field, '2001');
    await tester.pump();
    expect(map().circles.single.radius, 2000000,
        reason: 'Invalid input preserves the last valid circle');
    expect(find.text('Ingresa un número entero entre 5 y 2000 km.'),
        findsOneWidget);
    expect(locationTaps, 0,
        reason: 'Radius controls must not open the location picker');
    const replacement = RequestLocationSelection(
        latitude: 10.5, longitude: -66.8, source: RequestLocationSource.mapTap);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: RequestSearchArea(
          controller: radius, selection: replacement, onLocationTap: () {}),
    )));
    expect(map().circles.single.center, const google.LatLng(10.5, -66.8));
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 3.0]) {
      for (final mapError in [false, true]) {
        testWidgets('map card at $width / ${scale}x with error=$mapError',
            (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 1100);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final radius = TextEditingController(text: '50');
          addTearDown(radius.dispose);
          final captureKey = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
              key: captureKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                home: MediaQuery(
                    data: MediaQueryData(
                      size: Size(width, 1100),
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true,
                      padding: const EdgeInsets.only(top: 44, bottom: 34),
                    ),
                    child: Scaffold(
                        backgroundColor: AppColors.background,
                        body: SafeArea(
                          child: SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: RequestSearchArea(
                                  controller: radius,
                                  selection: _selection,
                                  onLocationTap: () {})),
                        ))),
              )));
          final map = tester.widget<GuiaGoogleMap>(find.byType(GuiaGoogleMap));
          if (mapError) {
            map.onMapError!();
          } else {
            final controller = _MapController();
            when(() => controller.moveCamera(any())).thenAnswer((_) async {});
            when(() => controller.animateCamera(any()))
                .thenAnswer((_) async {});
            map.onMapCreated!(controller);
          }
          await tester.pump();
          if (mapError) {
            expect(find.text('Reintentar'), findsOneWidget);
          } else {
            await tester.tap(find.byKey(const Key('fit-search-radius')));
            await tester.pump();
          }
          final increase = stepButton('Ampliar radio en 1 kilómetro');
          await tester.ensureVisible(increase);
          await tester.pump();
          await tester.tap(increase);
          await tester.pump();
          expect(radius.text, '51');
          expect(
              tester.getSize(increase).shortestSide, greaterThanOrEqualTo(48));
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await capture(tester, captureKey,
              'map-area-${width.toInt()}-${scale.toInt()}x-error-$mapError');
        }, semanticsEnabled: true);
      }
    }
  }
}

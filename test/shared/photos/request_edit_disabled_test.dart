import 'dart:ui' show Tristate;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photo_gallery.dart';
import '../../features/home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

void main() {
  setUpAll(qa.loadQaFonts);
  for (final width in [320.0, 375.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'disabled request edit stays visible and untappable at $width / $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true,
                      padding: const EdgeInsets.only(top: 44, bottom: 34)),
                  child: child!),
              home: const Scaffold(
                  body: SafeArea(
                      child: SingleChildScrollView(
                          padding: EdgeInsets.all(24),
                          child: RequestPhotoGallery(
                              urls: [], showEditAction: true)))),
            )));
        final action = find.byKey(const Key('edit-request'));
        expect(action, findsOneWidget);
        final button = tester.widget(action);
        expect(
            button is IconButton
                ? button.onPressed
                : (button as TextButton).onPressed,
            isNull);
        expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
        expect(
            tester
                .getSemantics(action)
                .getSemanticsData()
                .flagsCollection
                .isEnabled,
            Tristate.isFalse);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await qa.capture(tester, key, 'edit-disabled-$width-${scale}x');
      }, semanticsEnabled: true);
    }
  }
}

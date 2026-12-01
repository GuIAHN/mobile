import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/core/theme/app_typography.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/chat_purchase_actions.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

void main() {
  setUpAll(qa.loadQaFonts);
  for (final isStore in [false, true]) {
    for (final width in [320.0, 430.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('purchase menu $isStore at $width/$scale', (tester) async {
          tester.view.physicalSize = Size(width, 850);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          var calls = 0;
          final key = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
              key: key,
              child: MaterialApp(
                theme: AppTheme.light(),
                debugShowCheckedModeBanner: false,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(scale),
                        disableAnimations: true,
                        padding: const EdgeInsets.only(top: 44, bottom: 34)),
                    child: child!),
                home: Scaffold(
                    appBar: AppBar(
                        title: Text('Multirepuestos El Pana',
                            style: AppTypography.title),
                        actions: [
                      ChatPurchaseActions(
                          isStore: isStore, onCancel: () => calls++)
                    ])),
              )));
          final trigger = find.byTooltip('Opciones de compra');
          expect(tester.getSize(trigger).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(trigger).height, greaterThanOrEqualTo(48));
          await tester.tap(trigger);
          await tester.pumpAndSettle();
          expect(calls, 0);
          final item = find.byType(PopupMenuItem<String>);
          expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
          expect(tester.getBottomRight(item).dx, lessThanOrEqualTo(width));
          expect(tester.takeException(), isNull);
          await qa.capture(
              tester, key, 'purchase-menu-$isStore-$width-${scale}x');
          await tester
              .tap(find.text(isStore ? 'No lo entregaré' : 'Cancelar compra'));
          await tester.pumpAndSettle();
          expect(calls, 1);
        });
      }
    }
  }

  for (final cancelling in [false, true]) {
    testWidgets('busy action cannot submit cancellation $cancelling',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              appBar: AppBar(actions: [
        ChatPurchaseActions(
            isStore: true,
            isCancelling: cancelling,
            isDelivering: !cancelling,
            onCancel: () => calls++),
      ]))));
      expect(find.byType(PopupMenuItem<String>), findsNothing);
      expect(calls, 0);
      if (cancelling) {
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      } else {
        expect(
            tester
                .widget<PopupMenuButton<String>>(
                    find.byType(PopupMenuButton<String>))
                .enabled,
            isFalse);
      }
    });
  }
}

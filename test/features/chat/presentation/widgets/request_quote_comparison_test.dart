import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/service_type.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/quoted_request.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/quoted_request_comparison.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photo_gallery.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

void main() {
  setUpAll(qa.loadQaFonts);
  for (final width in [320.0, 430.0]) {
    testWidgets(
        'snapshot and current request remain distinct and readable at $width and 2x',
        (tester) async {
      tester.view.physicalSize = Size(width, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: AppTheme.light(),
            debugShowCheckedModeBanner: false,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    disableAnimations: true,
                    textScaler: const TextScaler.linear(2),
                    padding: const EdgeInsets.only(top: 44, bottom: 34)),
                child: child!),
            home: Scaffold(
                body: SafeArea(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: QuotedRequestComparison(
                            request: ChatThread(
                                id: 'r',
                                title: 'Repuesto',
                                requestType: ServiceType.spareParts,
                                unreadCount: 0,
                                conversationCount: 1,
                                lastActivityAt: DateTime.utc(2026),
                                contentVersion: 3,
                                quotedRequestVersion: 2,
                                requestChangedSinceQuote: true,
                                details: 'Descripción actualizada',
                                photoUrls: const [
                                  'https://example.com/current.jpg'
                                ],
                                quotedRequest: const QuotedRequest(
                                    details: 'Descripción al cotizar',
                                    photoUrls: [
                                      'https://example.com/old.jpg',
                                      'https://example.com/old2.jpg'
                                    ])))))),
          )));
      await tester.pumpAndSettle();
      expect(find.text('El cliente cambió la solicitud; revisa tu cotización'),
          findsNothing);
      expect(find.text('Descripción al cotizar'), findsOneWidget);
      expect(find.text('Descripción actualizada'), findsOneWidget);
      expect(find.text('Editar solicitud'), findsNothing);
      expect(
          tester
              .widgetList<RequestPhotoGallery>(find.byType(RequestPhotoGallery))
              .map((g) => g.urls.length),
          [2, 1]);
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'quoted-request-$width');
    });
  }
}

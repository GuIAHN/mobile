import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/active_offer_header_card.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/chat_conversation_card.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photo_image.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

void main() {
  setUpAll(qa.loadQaFonts);
  final photos = List.generate(5, (i) => 'https://example.com/offer-$i.jpg');
  ChatConversation offer() => ChatConversation(
      id: 'chat',
      threadId: 'request',
      participantName: 'Repuestos Central',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026),
      offerId: 'offer',
      offerStatus: 'SENT',
      hasQuote: true,
      price: 50,
      sparePhotoUrls: photos,
      requestChangedSinceQuote: true);

  testWidgets(
      'a changed request adds no card warning and keeps the priced offer purchasable',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: ActiveOfferHeaderCard(
                    details: offer(),
                    isStore: false,
                    onBuyPressed: () => tapped = true)))));
    await tester.pumpAndSettle();
    expect(find.text('Cotizado antes de tu último cambio'), findsNothing);
    final buy = find.byKey(const Key('buy-offer-button'));
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final surface in ['comparison', 'chat']) {
    for (final width in [320.0, 430.0]) {
      testWidgets('$surface opens every offer photo at $width with 2x text',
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
                          child: surface == 'comparison'
                              ? Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: ChatConversationCard(
                                      conversation: offer(), onTap: () {}))
                              : ActiveOfferHeaderCard(
                                  details: offer(), isStore: false)))),
            )));
        await tester.pumpAndSettle();
        expect(find.text('Cotizado antes de tu último cambio'), findsNothing);
        final thumbnail = surface == 'comparison'
            ? find.byKey(const Key('offer-gallery-thumbnail'))
            : find.bySemanticsLabel('Ampliar imagen de la oferta');
        await tester.ensureVisible(thumbnail);
        expect(
            tester.getSize(thumbnail).shortestSide, greaterThanOrEqualTo(48));
        await tester.tap(thumbnail);
        await tester.pumpAndSettle();
        expect(find.text('Foto 1 de 5'), findsOneWidget);
        for (var i = 1; i < 5; i++) {
          await tester.tap(find.byTooltip('Foto siguiente'));
          await tester.pumpAndSettle();
          expect(find.text('Foto ${i + 1} de 5'), findsOneWidget);
        }
        expect(
            tester
                .widgetList<RequestPhotoImage>(find.byType(RequestPhotoImage))
                .any((photo) => photo.url == photos.last),
            isTrue);
        expect(tester.takeException(), isNull);
        await qa.capture(tester, key, 'offer-gallery-$surface-$width');
      }, semanticsEnabled: true);
    }
  }
}

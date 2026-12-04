import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/utils/media_url.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/active_offer_header_card.dart';

void main() {
  ChatConversation offer(String status) => ChatConversation(
        id: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 22),
        offerId: 'offer-1',
        offerStatus: status,
        hasQuote: true,
        price: 125,
        storeRating: 4.5,
        storeReviewCount: 12,
      );

  Future<void> pumpCard(
    WidgetTester tester,
    ChatConversation details, {
    double textScale = 1,
    bool isStore = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ActiveOfferHeaderCard(
              details: details,
              isStore: isStore,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('uses audience-specific catch-all copy in chat offer context',
      (tester) async {
    final details = ChatConversation(
      id: 'conversation-1',
      threadId: 'request-1',
      participantName: 'Repuestos Central',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 8, 22),
      offerId: 'offer-1',
      offerStatus: 'INQUIRY',
      isInquiry: true,
      subcategoryName: 'Otro',
      subcategoryIsCatchAll: true,
      categoryName: 'Electricidad',
    );

    await pumpCard(tester, details);
    expect(
      find.text('Electricidad › No sé cuál exactamente'),
      findsOneWidget,
    );

    await pumpCard(tester, details, isStore: true);
    expect(
      find.text('Electricidad › Sin categoría exacta — ver descripción'),
      findsOneWidget,
    );
    expect(find.text('Otro'), findsNothing);
  });

  testWidgets('keeps spare brand together with the catch-all category path',
      (tester) async {
    final details = ChatConversation(
      id: 'conversation-brand-category',
      threadId: 'request-1',
      participantName: 'Repuestos Central',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 9, 3),
      offerStatus: 'SENT',
      hasQuote: true,
      price: 125,
      spareBrand: 'Denso Premium',
      subcategoryName: 'Nombre administrativo variable',
      subcategoryIsCatchAll: true,
      categoryName: 'Electricidad',
    );

    await pumpCard(tester, details);
    expect(
      find.text('Denso Premium · Electricidad › No sé cuál exactamente'),
      findsOneWidget,
    );

    await pumpCard(tester, details, isStore: true);
    expect(
      find.text(
        'Denso Premium · Electricidad › '
        'Sin categoría exacta — ver descripción',
      ),
      findsOneWidget,
    );
    expect(find.text('Nombre administrativo variable'), findsNothing);
  });

  testWidgets('keeps cancellation out of the offer summary for both roles',
      (tester) async {
    for (final isStore in [false, true]) {
      await pumpCard(tester, offer('BOUGHT'), isStore: isStore);
      expect(find.text('Cancelar'), findsNothing);
      expect(find.text('No lo entregaré'), findsNothing);
      expect(find.text('Marcar como entregado'), findsNothing);
      expect(find.byTooltip('Ver detalle de la compra'), findsOneWidget);
      expect(tester.getSize(find.byType(ActiveOfferHeaderCard)).height,
          lessThan(90));
    }
  });

  testWidgets('renders cancelled as terminal and removes purchase actions',
      (tester) async {
    await pumpCard(
      tester,
      ChatConversation(
        id: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 22),
        offerId: 'offer-1',
        offerStatus: 'CANCELLED',
        hasQuote: true,
        price: 125,
        cancelSource: 'SYSTEM',
        cancelReason: 'Sin confirmación de entrega',
      ),
    );

    expect(find.text('COMPRA CANCELADA'), findsOneWidget);
    expect(find.text('Compra cancelada automáticamente'), findsOneWidget);
    expect(find.text('Sin confirmación de entrega'), findsOneWidget);
    expect(find.text('Cancelar'), findsNothing);
    expect(find.textContaining('Comprar Ahora'), findsNothing);
  });

  testWidgets('opens the offer image in the full-screen viewer',
      (tester) async {
    const backendImage = 'http://localhost:3000/uploads/offers/repuesto.jpg';
    await pumpCard(
      tester,
      ChatConversation(
        id: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 22),
        offerId: 'offer-1',
        offerStatus: 'SENT',
        hasQuote: true,
        price: 125,
        sparePhotoUrl: backendImage,
      ),
    );

    final photo = find.bySemanticsLabel('Ampliar imagen de la oferta');
    expect(photo, findsOneWidget);
    await tester.tap(photo);
    await tester.pump();

    expect(find.byTooltip('Cerrar fotos'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    final viewerImage = tester.widget<Image>(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(Image),
      ),
    );
    expect(
      (viewerImage.image as NetworkImage).url,
      resolveMediaUrl(backendImage),
    );
  });

  testWidgets('uses the backend total when delivery is included',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCard(
      tester,
      ChatConversation(
        id: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 22),
        offerId: 'offer-1',
        offerStatus: 'SENT',
        hasQuote: true,
        price: 125,
        deliveryCost: 25,
        totalCost: 150,
        spareBrand: 'Pastillas de frenos',
        vehicleTitle: 'BMW 5 Series 1984',
      ),
    );

    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text(r'$125.00'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text(r'$25.00'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.byKey(const Key('offer-total-cost')), findsOneWidget);

    final priceTop =
        tester.getTopLeft(find.byKey(const Key('offer-product-cost'))).dy;
    final titleTop = tester.getTopLeft(find.text('Pastillas de frenos')).dy;
    expect(
      (priceTop - titleTop).abs(),
      lessThan(56),
      reason: 'El precio debe compartir el bloque visual con la oferta.',
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('offer-total-cost'))).dy,
      greaterThan(priceTop),
    );
  });

  testWidgets('labels a price-less inquiry as open instead of quoted',
      (tester) async {
    await pumpCard(
      tester,
      ChatConversation(
        id: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 22),
        offerId: 'offer-1',
        offerStatus: 'INQUIRY',
        hasQuote: true,
        isInquiry: true,
      ),
    );

    expect(find.text('CONSULTA ABIERTA'), findsOneWidget);
    expect(find.text('OFERTA COTIZADA'), findsNothing);
    expect(find.text('A convenir'), findsOneWidget);
  });

  testWidgets('remains usable on a small phone with scaled text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCard(
      tester,
      ChatConversation(
        id: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 22),
        offerId: 'offer-1',
        offerStatus: 'BOUGHT',
        hasQuote: true,
        price: 125,
        spareBrand: 'Repuesto original de alto rendimiento',
        vehicleTitle: 'Toyota Land Cruiser 2026',
      ),
      textScale: 1.5,
    );

    expect(find.text('Cancelar'), findsNothing);
    await tester.tap(find.byTooltip('Ver detalle de la compra'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle de la oferta'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

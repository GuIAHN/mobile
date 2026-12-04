import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/providers/current_user_provider.dart';
import 'package:guiautomotriz_mobile/core/services/socket_service.dart';
import 'package:guiautomotriz_mobile/core/theme/app_colors.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_message.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/repositories/chat_repository.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/pages/chat_conversation_page.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockChatRepository extends Mock implements ChatRepository {}

class _MockSocketService extends Mock implements SocketService {}

void main() {
  testWidgets('store reveals the buyer only after a confirmed detail response',
      (tester) async {
    final repository = _MockChatRepository();
    when(() => repository.getRequestDetail(any(), role: UserRole.store))
        .thenAnswer((_) async => const Left(NotFoundFailure()));
    final socket = _MockSocketService();
    final offers = StreamController<Map<String, dynamic>>.broadcast();
    addTearDown(offers.close);
    ChatConversation details(String status) => ChatConversation(
          id: 'conversation-1',
          threadId: 'request-1',
          participantName: 'Taller El Motor',
          lastMessage: '',
          unreadCount: 0,
          lastMessageAt: DateTime.utc(2026, 8, 24),
          offerId: 'offer-1',
          offerStatus: status,
          hasQuote: true,
          price: 125,
        );
    Either<Failure, ChatConversation> response = Right(details('SENT'));
    when(() => repository.getConversationDetails('conversation-1'))
        .thenAnswer((_) async => response);
    when(() => repository.getMessages('conversation-1'))
        .thenAnswer((_) async => Right([
              ChatMessage(
                  id: 'message-1',
                  conversationId: 'conversation-1',
                  senderId: 'buyer-1',
                  senderName: 'Taller El Motor',
                  isFromMe: false,
                  content: '¿Tienes la pieza?',
                  createdAt: DateTime.utc(2026, 8, 24)),
            ]));
    when(() => repository.markAsRead('conversation-1'))
        .thenAnswer((_) async => const Right(null));
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onOfferUpdated).thenAnswer((_) => offers.stream);
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onMessage).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentRoleProvider.overrideWithValue(UserRole.store),
        chatRepositoryProvider.overrideWithValue(repository),
        socketServiceProvider.overrideWithValue(socket)
      ],
      child: const MaterialApp(
          home: ChatConversationPage(conversationId: 'conversation-1')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Taller El Motor'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Taller El Motor')), findsNothing);
    expect(find.byKey(const Key('generic-buyer-avatar')), findsOneWidget);

    // A realtime signal triggers a refetch, but cannot reveal identity while
    // the persisted detail still reports SENT or that request fails.
    offers.add({'offerId': 'offer-1', 'status': 'BOUGHT'});
    await tester.pumpAndSettle();
    expect(find.text('Taller El Motor'), findsNothing);
    response = const Left(ServerFailure(message: 'No se pudo actualizar'));
    offers.add({'offerId': 'offer-1', 'status': 'BOUGHT'});
    await tester.pumpAndSettle();
    expect(find.text('Taller El Motor'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Taller El Motor')), findsNothing);

    response = Right(details('BOUGHT'));
    offers.add({'offerId': 'offer-1', 'status': 'BOUGHT'});
    await tester.pumpAndSettle();
    expect(find.text('Taller El Motor'), findsOneWidget);
    expect(find.byKey(const Key('generic-buyer-avatar')), findsNothing);
    expect(tester.takeException(), isNull);
  }, semanticsEnabled: true);

  testWidgets('submits delivery only once while the first request is pending',
      (tester) async {
    final repository = _MockChatRepository();
    when(() => repository.getRequestDetail(any(), role: UserRole.store))
        .thenAnswer((_) async => const Left(NotFoundFailure()));
    final socket = _MockSocketService();
    final delivery = Completer<Either<Failure, void>>();
    final details = ChatConversation(
      id: 'conversation-1',
      threadId: 'request-1',
      participantName: 'Carlos',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 8, 24),
      offerId: 'offer-1',
      offerStatus: 'BOUGHT',
      hasQuote: true,
      price: 125,
      subcategoryName: 'Pastillas de freno',
    );

    when(() => repository.getConversationDetails('conversation-1'))
        .thenAnswer((_) async => Right(details));
    when(() => repository.getMessages('conversation-1'))
        .thenAnswer((_) async => const Right([]));
    when(() => repository.markAsRead('conversation-1'))
        .thenAnswer((_) async => const Right(null));
    when(() => repository.deliverOffer('offer-1'))
        .thenAnswer((_) => delivery.future);
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onMessage).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentRoleProvider.overrideWithValue(UserRole.store),
          chatRepositoryProvider.overrideWithValue(repository),
          socketServiceProvider.overrideWithValue(socket),
        ],
        child: const MaterialApp(
          home: ChatConversationPage(conversationId: 'conversation-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final deliverButton = find.byKey(const Key('deliver-offer-button'));
    await tester.tap(deliverButton);
    await tester.tap(deliverButton);
    await tester.pump();

    verify(() => repository.deliverOffer('offer-1')).called(1);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(deliverButton).onPressed,
      isNull,
    );

    delivery.complete(const Right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('store can open the decline flow from an inquiry chat',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MockChatRepository();
    when(() => repository.getRequestDetail(any(), role: UserRole.store))
        .thenAnswer((_) async => const Left(NotFoundFailure()));
    final socket = _MockSocketService();
    final details = ChatConversation(
      id: 'conversation-1',
      threadId: 'request-1',
      participantName: 'Carlos',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 8, 24),
      offerId: 'offer-1',
      offerStatus: 'INQUIRY',
      searchMatchId: 'match-1',
      hasQuote: true,
      isInquiry: true,
      subcategoryName: 'Otro',
      subcategoryIsCatchAll: true,
      categoryName: 'Electricidad',
    );

    when(() => repository.getConversationDetails('conversation-1'))
        .thenAnswer((_) async => Right(details));
    when(() => repository.getMessages('conversation-1'))
        .thenAnswer((_) async => const Right([]));
    when(() => repository.markAsRead('conversation-1'))
        .thenAnswer((_) async => const Right(null));
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onMessage).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentRoleProvider.overrideWithValue(UserRole.store),
          chatRepositoryProvider.overrideWithValue(repository),
          socketServiceProvider.overrideWithValue(socket),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const ChatConversationPage(
            conversationId: 'conversation-1',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('CONSULTA ABIERTA'), findsOneWidget);
    expect(
      find.text('Electricidad › Sin categoría exacta — ver descripción'),
      findsOneWidget,
    );
    expect(find.text('Otro'), findsNothing);
    expect(find.text('Cotizar'), findsOneWidget);
    expect(find.text('Declinar'), findsOneWidget);

    void expectCompactHorizontalActions() {
      final declineButton = find.byKey(const Key('decline-inquiry-button'));
      final quoteButton = find.byKey(const Key('quote-inquiry-button'));
      final declineRect = tester.getRect(declineButton);
      final quoteRect = tester.getRect(quoteButton);
      final declineWidget = tester.widget<OutlinedButton>(declineButton);
      final declineBorder = declineWidget.style?.side?.resolve(<WidgetState>{});

      expect(declineRect.center.dx, lessThan(quoteRect.center.dx));
      expect(
        (declineRect.center.dy - quoteRect.center.dy).abs(),
        lessThan(1),
      );
      expect(declineRect.height, greaterThanOrEqualTo(48));
      expect(quoteRect.height, greaterThanOrEqualTo(48));
      expect(declineBorder?.color, AppColors.border);
      expect(declineBorder?.width, 1.5);
      expect(
        tester.getSize(find.byKey(const Key('inquiry-actions-bar'))).height,
        lessThanOrEqualTo(60),
      );
    }

    expectCompactHorizontalActions();

    tester.view.physicalSize = const Size(430, 932);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expectCompactHorizontalActions();

    await tester.tap(find.text('Declinar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Declinar solicitud'), findsOneWidget);
    expect(find.text('Sin stock'), findsOneWidget);

    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cotizar'));
    await tester.pumpAndSettle();

    expect(find.text('Enviar oferta'), findsOneWidget);
  });
  testWidgets('a sold request blocks quoting even if refreshed chat is stale',
      (tester) async {
    final repository = _MockChatRepository();
    when(() => repository.getRequestDetail(any(), role: UserRole.store))
        .thenAnswer((_) async => const Left(NotFoundFailure()));
    final socket = _MockSocketService();
    final details = ChatConversation(
      id: 'conversation-1',
      threadId: 'request-1',
      participantName: 'Carlos',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 8, 24),
      offerId: 'offer-1',
      offerStatus: 'INQUIRY',
      searchMatchId: 'match-1',
      hasQuote: true,
      isInquiry: true,
      subcategoryName: 'Pastillas de freno',
    );
    when(() => repository.getConversationDetails('conversation-1'))
        .thenAnswer((_) async => Right(details));
    when(() => repository.getMessages('conversation-1'))
        .thenAnswer((_) async => Right([
              ChatMessage(
                  id: 'message-1',
                  conversationId: 'conversation-1',
                  senderId: 'client-1',
                  senderName: 'Carlos',
                  isFromMe: false,
                  content: 'Necesito frenos delanteros.',
                  createdAt: DateTime.utc(2026, 8, 24)),
              ...List.generate(
                  40,
                  (index) => ChatMessage(
                        id: 'previous-$index',
                        conversationId: 'conversation-1',
                        senderId: 'client-1',
                        senderName: 'Carlos',
                        isFromMe: false,
                        content: 'Mensaje anterior $index',
                        createdAt: DateTime.utc(2026, 8, 23)
                            .subtract(Duration(minutes: index)),
                      )),
            ]));
    when(() => repository.markAsRead('conversation-1'))
        .thenAnswer((_) async => const Right(null));
    when(() => repository.quoteOffer(
              offerId: any(named: 'offerId'),
              price: any(named: 'price'),
              unitPrice: any(named: 'unitPrice'),
              updateDeliveryCost: any(named: 'updateDeliveryCost'),
              deliveryCost: any(named: 'deliveryCost'),
              brand: any(named: 'brand'),
              photoPath: any(named: 'photoPath'),
              sparePhotoUrls: any(named: 'sparePhotoUrls'),
              message: any(named: 'message'),
            ))
        .thenAnswer((_) async => const Left(RequestUnavailableFailure(
            RequestUnavailableReason.soldByAnotherStore)));
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onMessage).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentRoleProvider.overrideWithValue(UserRole.store),
        chatRepositoryProvider.overrideWithValue(repository),
        socketServiceProvider.overrideWithValue(socket),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
            padding: const EdgeInsets.fromLTRB(0, 32, 0, 24),
            viewPadding: const EdgeInsets.fromLTRB(0, 32, 0, 24),
          ),
          child: child!,
        ),
        home: const ChatConversationPage(conversationId: 'conversation-1'),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(tester.widget<ListView>(find.byType(ListView)).controller!.offset,
        greaterThan(0));
    await tester.tap(find.text('Cotizar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byWidgetPredicate((widget) =>
            widget is TextField && widget.decoration?.hintText == '00.00'),
        '125');
    await tester.pump();
    await tester.ensureVisible(find.text('ENVIAR OFERTA'));
    await tester.tap(find.text('ENVIAR OFERTA'));
    await tester.pumpAndSettle();
    expect(find.text('Esta solicitud ya fue vendida por otra tienda.'),
        findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('close-quote-sheet')));
    await tester.tap(find.byKey(const Key('close-quote-sheet')));
    await tester.pumpAndSettle();
    expect(find.text('Cotizar'), findsNothing);
    expect(find.text('Declinar'), findsNothing);
    expect(find.text('CONSULTA ABIERTA'), findsNothing);
    expect(
        tester
            .widget<CustomScrollView>(find.byType(CustomScrollView))
            .controller!
            .offset,
        0);
    expect(find.text('Mensaje anterior 39'), findsOneWidget);
    verify(() => repository.getConversationDetails('conversation-1')).called(2);
    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final size in const [Size(320, 700), Size(430, 932), Size(700, 320)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.text('Esta solicitud ya fue vendida por otra tienda.'),
          findsOneWidget);
      expect(find.text('Cotizar'), findsNothing);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });
}

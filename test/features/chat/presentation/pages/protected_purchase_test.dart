import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/service_type.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/providers/current_user_provider.dart';
import 'package:guiautomotriz_mobile/core/services/socket_service.dart';
import 'package:guiautomotriz_mobile/core/utils/formatters.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/repositories/chat_repository.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/pages/chat_conversation_page.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/confirm_purchase_dialog.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/purchase_price_changed_dialog.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/store_contact_sheet.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/cancel_purchase_dialog.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/non_delivery_dialog.dart';

class _Repository extends Mock implements ChatRepository {}

class _Socket extends Mock implements SocketService {}

ChatConversation offer(double subtotal,
        {String status = 'SENT', DateTime? markedAt}) =>
    ChatConversation(
      id: 'c',
      threadId: 'r',
      participantName: 'Repuestos Central',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 11, 12),
      offerId: 'o',
      offerStatus: status,
      storeMarkedDeliveredAt: markedAt,
      consolidationDeadlineAt: markedAt?.add(const Duration(hours: 48)),
      hasQuote: true,
      price: subtotal,
      deliveryCost: 5,
      subcategoryName: 'Batería',
    );

void main() {
  setUpAll(qa.loadQaFonts);
  late _Repository repository;
  late _Socket socket;
  late Either<Failure, ChatConversation> response;

  setUp(() {
    repository = _Repository();
    socket = _Socket();
    response = Right(offer(50));
    when(() => repository.getConversationDetails('c'))
        .thenAnswer((_) async => response);
    when(() => repository.getMessages('c'))
        .thenAnswer((_) async => const Right([]));
    when(() => repository.markAsRead('c'))
        .thenAnswer((_) async => const Right(null));
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onMessage).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());
  });

  Future<void> open(WidgetTester tester,
      {double textScale = 1,
      UserRole role = UserRole.consumer,
      bool reviewUpdate = false,
      Future<ChatThread?> Function()? requestLoader,
      Future<List<ChatConversation>> Function()? comparisonLoader}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentRoleProvider.overrideWithValue(role),
        if (requestLoader != null)
          requestDetailProvider((requestId: 'r', role: role))
              .overrideWith((ref) => requestLoader()),
        if (comparisonLoader != null)
          chatConversationsProvider('r')
              .overrideWith((ref) => comparisonLoader()),
        chatRepositoryProvider.overrideWithValue(repository),
        socketServiceProvider.overrideWithValue(socket),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(textScale),
                padding: const EdgeInsets.only(top: 44, bottom: 34)),
            child: child!),
        home: ChatConversationPage(
            conversationId: 'c',
            reviewOfferUpdate: reviewUpdate,
            updatedFields: const ['price', 'photos']),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final (width, scale) in [(320.0, 2.0), (390.0, 1.0), (430.0, 1.0)]) {
    testWidgets(
        'purchase header preserves actions at width $width and scale $scale',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      response = Right(
          offer(50, status: 'BOUGHT', markedAt: DateTime.utc(2026, 12, 3)));
      await open(tester, textScale: scale);
      if (scale == 1) {
        expect(
            tester.getSize(find.byKey(const Key('active-offer-scroll'))).height,
            lessThan(200));
      }
      final confirm = find.byKey(const Key('consensus-confirm-receipt'));
      await tester.ensureVisible(confirm);
      expect(tester.getSize(confirm).height, greaterThanOrEqualTo(48));
      await tester.tap(find.byTooltip('Ver datos de la tienda'));
      await tester.pumpAndSettle();
      expect(find.byType(StoreContactSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('buy-offer-button')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmPurchaseDialog), findsOneWidget);
    expect(find.textContaining('compromiso con la tienda'), findsOneWidget);
    await tester.tap(find.text('Sí, Confirmar'));
    await tester.pumpAndSettle();
  }

  for (final role in [UserRole.consumer, UserRole.store]) {
    testWidgets('$role can open cancellation from the consensus banner',
        (tester) async {
      response = Right(offer(50, status: 'BOUGHT'));
      await open(tester, role: role, requestLoader: () async => null);
      final button = find.byKey(const Key('consensus-request-cancellation'));
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
          find.byType(role == UserRole.store
              ? NonDeliveryDialog
              : CancelPurchaseDialog),
          findsOneWidget);
      verifyNever(
          () => repository.cancelOffer(any(), reason: any(named: 'reason')));
      verifyNever(() => repository.cancelSaleByStore(any(),
          reasonCode: any(named: 'reasonCode'), note: any(named: 'note')));
      expect(tester.takeException(), isNull);
    });
  }

  for (final status in ['SENT', 'DELIVERED', 'CANCELLED']) {
    testWidgets('purchase actions stay absent for $status', (tester) async {
      response = Right(offer(50, status: status));
      await open(tester);
      expect(find.byKey(const Key('consensus-request-cancellation')),
          findsNothing);
    });
  }

  testWidgets(
      'retained purchase data disables cancellation while refreshing or failed',
      (tester) async {
    response = Right(offer(50, status: 'BOUGHT'));
    await open(tester);
    expect(find.byKey(const Key('consensus-request-cancellation')),
        findsOneWidget);
    final pending = Completer<Either<Failure, ChatConversation>>();
    when(() => repository.getConversationDetails('c'))
        .thenAnswer((_) => pending.future);
    final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatConversationPage)));
    container.invalidate(chatConversationDetailsProvider('c'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
        tester
            .widget<OutlinedButton>(
                find.byKey(const Key('consensus-request-cancellation')))
            .onPressed,
        isNull);
    pending.complete(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<OutlinedButton>(
                find.byKey(const Key('consensus-request-cancellation')))
            .onPressed,
        isNull);
  });

  testWidgets(
      'buying refreshes cached request edit permissions without a socket event',
      (tester) async {
    var bought = false;
    var requestLoads = 0;
    when(() => repository.buyOffer('o', expectedTotal: 55))
        .thenAnswer((_) async {
      bought = true;
      response = Right(offer(50, status: 'BOUGHT'));
      return const Right(null);
    });
    await open(
      tester,
      requestLoader: () async {
        requestLoads++;
        return ChatThread(
            id: 'r',
            title: 'Solicitud',
            requestType: ServiceType.spareParts,
            unreadCount: 0,
            conversationCount: 1,
            lastActivityAt: DateTime.now(),
            isOpen: !bought,
            offerStatus: bought ? 'BOUGHT' : 'SENT');
      },
      comparisonLoader: () async =>
          [offer(50, status: bought ? 'BOUGHT' : 'SENT')],
    );
    final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatConversationPage)));
    const key = (requestId: 'r', role: UserRole.consumer);
    final sub =
        container.listen(requestEditingEnabledProvider(key), (_, __) {});
    await tester.pumpAndSettle();
    expect(container.read(requestEditingEnabledProvider(key)), isTrue);
    await confirm(tester);
    expect(requestLoads, greaterThanOrEqualTo(2));
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
    expect(find.byType(StoreContactSheet), findsOneWidget);
    await tester.tap(find.text('Volver al chat'));
    await tester.pumpAndSettle();
    expect(find.text('Ya recibí mi repuesto'), findsOneWidget);
    expect(find.byKey(const Key('buy-offer-button')), findsNothing);
    sub.close();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'leaving the chat during a purchase still locks and refreshes the request',
      (tester) async {
    var bought = false;
    var loads = 0;
    final pending = Completer<Either<Failure, void>>();
    when(() => repository.buyOffer('o', expectedTotal: 55))
        .thenAnswer((_) => pending.future);
    await open(tester,
        requestLoader: () async {
          loads++;
          return ChatThread(
              id: 'r',
              title: 'Solicitud',
              requestType: ServiceType.spareParts,
              unreadCount: 0,
              conversationCount: 1,
              lastActivityAt: DateTime.now(),
              isOpen: !bought,
              offerStatus: bought ? 'BOUGHT' : 'SENT');
        },
        comparisonLoader: () async =>
            [offer(50, status: bought ? 'BOUGHT' : 'SENT')]);
    final page = tester.element(find.byType(ChatConversationPage));
    final container = ProviderScope.containerOf(page);
    const key = (requestId: 'r', role: UserRole.consumer);
    final sub =
        container.listen(requestEditingEnabledProvider(key), (_, __) {});
    await tester.pumpAndSettle();
    expect(container.read(requestEditingEnabledProvider(key)), isTrue);
    await confirm(tester);
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
    unawaited(Navigator.of(page).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Volver a solicitudes')))));
    await tester.pumpAndSettle();
    expect(find.byType(ChatConversationPage), findsNothing);
    bought = true;
    response = Right(offer(50, status: 'BOUGHT'));
    pending.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(loads, greaterThanOrEqualTo(2));
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
    verify(() => repository.buyOffer('o', expectedTotal: 55)).called(1);
    sub.close();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'an updated-offer notification requires a fresh successful read before buying',
      (tester) async {
    final pending = Completer<Either<Failure, ChatConversation>>();
    when(() => repository.getConversationDetails('c'))
        .thenAnswer((_) => pending.future);
    await open(tester, reviewUpdate: true);
    expect(find.text('Actualizando oferta…'), findsOneWidget);
    expect(find.byKey(const Key('buy-offer-button')), findsNothing);
    pending.complete(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(find.text('Actualizar oferta'), findsOneWidget);
    expect(find.byKey(const Key('buy-offer-button')), findsNothing);
    when(() => repository.getConversationDetails('c'))
        .thenAnswer((_) async => Right(offer(75)));
    await tester.tap(find.text('Actualizar oferta'));
    await tester.pumpAndSettle();
    expect(find.text('La tienda actualizó: precio, fotos.'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('buy-offer-button')));
    await tester.tap(find.byKey(const Key('buy-offer-button')));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(ConfirmPurchaseDialog),
            matching: find.text(Formatters.currency(80))),
        findsOneWidget);
    verifyNever(() =>
        repository.buyOffer('o', expectedTotal: any(named: 'expectedTotal')));
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 430.0]) {
    testWidgets('purchase actions fit $width with 2x text and safe areas',
        (tester) async {
      tester.view.physicalSize = Size(width, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, textScale: 2);
      final buy = find.byKey(const Key('buy-offer-button'));
      await tester.ensureVisible(buy);
      await tester.pumpAndSettle();
      expect(tester.getSize(buy).height, greaterThanOrEqualTo(48));
      expect(tester.getBottomRight(buy).dx, lessThanOrEqualTo(width));
      expect(tester.takeException(), isNull);
      await tester.tap(buy);
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmPurchaseDialog), findsOneWidget);
      expect(find.textContaining('compromiso con la tienda'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      verifyNever(() =>
          repository.buyOffer('o', expectedTotal: any(named: 'expectedTotal')));
    });
  }

  testWidgets(
      'freezes the displayed total and prevents duplicate purchase submissions',
      (tester) async {
    final pending = Completer<Either<Failure, void>>();
    when(() => repository.buyOffer('o', expectedTotal: 55))
        .thenAnswer((_) => pending.future);
    await open(tester);
    await tester.tap(find.byKey(const Key('buy-offer-button')));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(ConfirmPurchaseDialog),
            matching: find.text(Formatters.currency(55))),
        findsOneWidget);
    // A later server response must not replace the amount in this dialog.
    response = Right(offer(75));
    final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatConversationPage)));
    container.invalidate(chatConversationDetailsProvider('c'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(ConfirmPurchaseDialog),
            matching: find.text(Formatters.currency(55))),
        findsOneWidget);
    await tester.tap(find.text('Sí, Confirmar'));
    await tester.pumpAndSettle();
    final button = tester
        .widget<ElevatedButton>(find.byKey(const Key('buy-offer-button')));
    expect(button.onPressed, isNull);
    await tester.tap(find.byKey(const Key('buy-offer-button')));
    pending.complete(const Left(ServerFailure(message: 'Intenta de nuevo')));
    await tester.pumpAndSettle();
    verify(() => repository.buyOffer('o', expectedTotal: 55)).called(1);
    verifyNever(() => repository.buyOffer('o', expectedTotal: 80));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a price conflict refreshes without buying and needs a new confirmation',
      (tester) async {
    final refresh = Completer<Either<Failure, ChatConversation>>();
    when(() => repository.buyOffer('o', expectedTotal: 55))
        .thenAnswer((_) async {
      when(() => repository.getConversationDetails('c'))
          .thenAnswer((_) => refresh.future);
      return const Left(OfferPriceChangedFailure(totalCost: 80));
    });
    when(() => repository.buyOffer('o', expectedTotal: 80))
        .thenAnswer((_) async {
      response = Right(offer(75, status: 'BOUGHT'));
      when(() => repository.getConversationDetails('c'))
          .thenAnswer((_) async => response);
      return const Right(null);
    });
    await open(tester);
    await confirm(tester);
    expect(find.text('Actualizando oferta…'), findsOneWidget);
    verify(() => repository.buyOffer('o', expectedTotal: 55)).called(1);
    refresh.complete(Right(offer(75)));
    await tester.pumpAndSettle();
    expect(find.text('Total actualizado: ${Formatters.currency(80)}'),
        findsOneWidget);
    verifyNever(() => repository.buyOffer('o', expectedTotal: 80));
    await tester.tap(find.text('Revisar oferta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('buy-offer-button')));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(ConfirmPurchaseDialog),
            matching: find.text(Formatters.currency(80))),
        findsOneWidget);
    verifyNever(() => repository.buyOffer('o', expectedTotal: 80));
    await tester.tap(find.text('Sí, Confirmar'));
    await tester.pumpAndSettle();
    verify(() => repository.buyOffer('o', expectedTotal: 80)).called(1);
    expect(find.byType(StoreContactSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'failed refresh keeps purchase blocked across closing and retrying',
      (tester) async {
    when(() => repository.buyOffer('o', expectedTotal: 55))
        .thenAnswer((_) async {
      response = const Left(NetworkFailure());
      return const Left(OfferPriceChangedFailure(totalCost: 80));
    });
    await open(tester);
    await confirm(tester);
    expect(find.textContaining('No pudimos actualizar'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Actualizar oferta'), findsOneWidget);
    await tester.tap(find.byKey(const Key('buy-offer-button')));
    await tester.pumpAndSettle();
    expect(find.byType(PurchasePriceChangedDialog), findsOneWidget);
    expect(find.byType(ConfirmPurchaseDialog), findsNothing);
    response = Right(offer(75));
    await tester.tap(find.text('Reintentar actualización'));
    await tester.pumpAndSettle();
    expect(find.text('Total actualizado: ${Formatters.currency(80)}'),
        findsOneWidget);
    verify(() => repository.buyOffer('o', expectedTotal: 55)).called(1);
    verifyNever(() => repository.buyOffer('o', expectedTotal: 80));
    expect(tester.takeException(), isNull);
  });
}

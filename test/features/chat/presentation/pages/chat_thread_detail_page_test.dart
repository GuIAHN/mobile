import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/user.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/account_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/service_type.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/error/error_mapper.dart';
import 'package:guiautomotriz_mobile/core/providers/current_user_provider.dart';
import 'package:guiautomotriz_mobile/core/utils/media_url.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_thread_model.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_threads_result.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/repositories/chat_repository.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/pages/chat_thread_detail_page.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockChatRepository extends Mock implements ChatRepository {}

void main() {
  ChatThread thread(
    String id, {
    String searchMatchId = 'match-1',
    String? details,
    String? partType,
    int? vehicleYear,
    bool hasOffer = false,
    bool isInquiry = false,
    String? matchState,
    String? offerStatus,
    double? offerPrice,
    String? conversationId,
    String? fotoUrl,
    List<String> photoUrls = const [],
    String subcategory = 'Pastillas de freno',
    bool subcategoryIsCatchAll = false,
    String? categoryName,
    int quotesCount = 0,
    DateTime? expiresAt,
    bool isShared = false,
    String? ownerId,
    bool isOpen = true,
    bool isExpired = false,
  }) =>
      ChatThread(
        id: id,
        title: 'Toyota Corolla',
        requestType: ServiceType.spareParts,
        unreadCount: 0,
        conversationCount: 0,
        lastActivityAt: DateTime.utc(2026, 8, 24),
        clientName: 'Carlos',
        subcategory: subcategory,
        subcategoryIsCatchAll: subcategoryIsCatchAll,
        categoryName: categoryName,
        searchMatchId: searchMatchId,
        details: details,
        partType: partType,
        vehicleYear: vehicleYear,
        hasOffer: hasOffer,
        isInquiry: isInquiry,
        matchState: matchState,
        offerStatus: offerStatus,
        offerPrice: offerPrice,
        conversationId: conversationId,
        fotoUrl: fotoUrl,
        photoUrls: photoUrls,
        quotesCount: quotesCount,
        expiresAt: expiresAt,
        isShared: isShared,
        clientId: ownerId,
        isOpen: isOpen,
        isExpired: isExpired,
      );

  ChatConversation inquiry(String id) => ChatConversation(
        id: id,
        threadId: 'request-1',
        participantName: 'Carlos',
        lastMessage: '',
        unreadCount: 0,
        lastMessageAt: DateTime.utc(2026, 8, 24),
        searchMatchId: 'match-1',
        isInquiry: true,
      );

  Widget subject({
    required ChatRepository repository,
    required List<ChatThread> threads,
    User? user,
    UserRole role = UserRole.store,
    List<ChatConversation> conversations = const [],
    TextScaler textScaler = TextScaler.noScaling,
    EdgeInsets safeAreaPadding = EdgeInsets.zero,
    List<ChatThread>? listThreads,
    Future<ChatThread?> Function()? loadDetail,
    VoidCallback? onLoadStoreList,
    String? updatedOfferId,
    void Function(Uri)? onChatOpened,
  }) {
    final router = GoRouter(
      initialLocation: '/sales/request-1',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(
            key: Key('home-shell'),
            body: Text('Solicitudes'),
            bottomNavigationBar: SizedBox(
              key: Key('main-menu'),
              height: 80,
            ),
          ),
        ),
        GoRoute(
          path: '/sales',
          builder: (_, __) => const Scaffold(body: Text('Ventas')),
        ),
        GoRoute(
          path: '/sales/:requestId',
          builder: (_, state) => ChatThreadDetailPage(
            threadId: state.pathParameters['requestId']!,
            updatedOfferId: updatedOfferId,
            updatedFields: const ['price'],
          ),
        ),
        GoRoute(
          path: '/chats/:conversationId',
          builder: (_, state) {
            onChatOpened?.call(state.uri);
            return const Scaffold(body: Text('Chat abierto'));
          },
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(user),
        currentRoleProvider.overrideWithValue(role),
        chatRepositoryProvider.overrideWithValue(repository),
        storeSalesRequestsProvider.overrideWith(
          (ref) async {
            onLoadStoreList?.call();
            return ChatThreadsResult(threads: listThreads ?? threads);
          },
        ),
        consumerRequestsProvider.overrideWith(
          (ref) async => ChatThreadsResult(
            threads: threads,
          ),
        ),
        chatConversationsProvider('request-1').overrideWith(
          (ref) async => conversations,
        ),
        requestDetailProvider((requestId: 'request-1', role: role))
            .overrideWith((ref) async {
          if (loadDetail != null) return loadDetail();
          for (final candidate in threads) {
            if (candidate.id == 'request-1') return candidate;
          }
          return null;
        }),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: textScaler,
            disableAnimations: true,
            padding: safeAreaPadding,
            viewPadding: safeAreaPadding,
          ),
          child: child!,
        ),
      ),
    );
  }

  const mechanic = User(
      id: 'owner',
      name: 'Taller',
      email: 'owner@example.test',
      role: UserRole.mechanic);
  for (final entry in [
    (mechanic, 'owner', true),
    (mechanic.copyWith(role: UserRole.workshop), 'owner', true),
    (mechanic, 'another', false),
    (mechanic.copyWith(approved: false), 'owner', false),
    (
      mechanic.copyWith(accountStatus: AccountStatus.pendingDeletion),
      'owner',
      false
    ),
    (mechanic.copyWith(role: UserRole.store), 'owner', false),
    (mechanic.copyWith(role: UserRole.consumer), 'owner', false),
  ]) {
    final (user, owner, allowed) = entry;
    testWidgets(
        'share access for ${user.role}, approved=${user.approved}, ${user.accountStatus}, owner=$owner',
        (tester) async {
      await tester.pumpWidget(subject(
          repository: _MockChatRepository(),
          threads: [thread('request-1', ownerId: owner)],
          role: user.role,
          user: user));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Compartir solicitud'),
          allowed ? findsOneWidget : findsNothing);
    });
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('owner creates, shares, copies and revokes with confirmation',
      (tester) async {
    final repository = _MockChatRepository();
    final link = Uri.https('guia.example', '/s/demo');
    var active = false;
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    final platformCalls = <MethodCall>[];
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      platformCalls.add(call);
      return ''; // Native sheet dismissed.
    });
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(shareChannel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    when(() => repository.enableRequestSharing('request-1'))
        .thenAnswer((_) async {
      active = true;
      return Right(link);
    });
    when(() => repository.revokeRequestSharing('request-1'))
        .thenAnswer((_) async {
      active = false;
      return const Right(null);
    });
    await tester.pumpWidget(subject(
        repository: repository,
        threads: const [],
        loadDetail: () async => thread('request-1', isShared: active),
        role: mechanic.role,
        user: mechanic));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Compartir solicitud'));
    await tester.pumpAndSettle();
    verifyNever(() => repository.enableRequestSharing('request-1'));
    await tapText(tester, 'Crear enlace');
    expect(find.text('Enlace activo'), findsOneWidget);
    expect(platformCalls, isEmpty);
    await tapText(tester, 'Compartir enlace');
    expect(platformCalls.single.arguments['text'], link.toString());
    expect(platformCalls.single.arguments['originWidth'], greaterThan(0));
    await tapText(tester, 'Copiar enlace');
    expect(copied, link.toString());
    expect(find.text('Enlace copiado'), findsOneWidget);
    verify(() => repository.enableRequestSharing('request-1')).called(1);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Compartir solicitud'));
    await tester.pumpAndSettle();
    expect(find.text('Enlace activo'), findsOneWidget);
    await tapText(tester, 'Desactivar enlace');
    await tapText(tester, 'Conservar enlace');
    verifyNever(() => repository.revokeRequestSharing('request-1'));
    await tapText(tester, 'Desactivar enlace');
    await tapText(tester, 'Desactivar enlace');
    expect(find.text('Crear enlace'), findsOneWidget);
    expect(copied, link.toString());
    verify(() => repository.revokeRequestSharing('request-1')).called(1);
  });

  testWidgets('closing during link retrieval never opens the system menu',
      (tester) async {
    final repo = _MockChatRepository();
    final pending = Completer<Either<Failure, Uri>>();
    when(() => repo.enableRequestSharing('request-1'))
        .thenAnswer((_) => pending.future);
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    var attempts = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      attempts++;
      throw PlatformException(code: 'unavailable');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(subject(
        repository: repo,
        threads: [thread('request-1', isShared: true)],
        role: mechanic.role,
        user: mechanic));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Compartir solicitud'));
    await tester.pumpAndSettle();
    final share = find.text('Compartir enlace');
    await tester.tap(share);
    await tester.pump();
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    final link = Uri.https('example.test', '/s/demo');
    pending.complete(Right(link));
    await tester.pumpAndSettle();
    expect(attempts, 0);

    when(() => repo.enableRequestSharing('request-1'))
        .thenAnswer((_) async => Right(link));
    await tester.tap(find.byTooltip('Compartir solicitud'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Compartir enlace');
    expect(attempts, 1);
    expect(find.textContaining('Puedes copiar el enlace'), findsOneWidget);
    expect(find.text('Enlace activo'), findsOneWidget);
    expect(find.text('Copiar enlace'), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
        'share sheet retries offline and fits large text at ${size.width}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = _MockChatRepository();
      var active = false;
      final pending = Completer<Either<Failure, Uri>>();
      when(() => repo.enableRequestSharing('request-1'))
          .thenAnswer((_) => pending.future);
      await tester.pumpWidget(subject(
          repository: repo,
          threads: const [],
          loadDetail: () async => thread('request-1', isShared: active),
          role: mechanic.role,
          user: mechanic,
          textScaler: const TextScaler.linear(1.6),
          safeAreaPadding: const EdgeInsets.only(top: 24, bottom: 18)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Compartir solicitud'));
      await tester.pumpAndSettle();
      final create = find.text('Crear enlace');
      await tester.ensureVisible(create);
      await tester.tap(create);
      await tester.pump();
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      pending.complete(const Left(NetworkFailure()));
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión a internet.'), findsOneWidget);
      when(() => repo.enableRequestSharing('request-1')).thenAnswer((_) async {
        active = true;
        return Right(Uri.https('example.test', '/s/link'));
      });
      await tapText(tester, 'Crear enlace');
      expect(find.text('Enlace activo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final state in [
    'quoted',
    'bought',
    'delivered',
    'cancelled',
    'closed',
    'expired',
    'pastDate'
  ]) {
    testWidgets('request edit availability: $state', (tester) async {
      final request = thread('request-1',
          quotesCount: 2,
          hasOffer: state == 'quoted' ||
              state == 'bought' ||
              state == 'delivered' ||
              state == 'cancelled',
          offerStatus: switch (state) {
            'bought' => 'BOUGHT',
            'delivered' => 'DELIVERED',
            'cancelled' => 'CANCELLED',
            _ => 'SENT'
          },
          isOpen: state != 'closed' && state != 'cancelled',
          isExpired: state == 'expired',
          expiresAt:
              state == 'pastDate' ? DateTime.utc(2020) : DateTime.utc(2099));
      await tester.pumpWidget(subject(
          repository: _MockChatRepository(),
          threads: [request],
          role: UserRole.consumer));
      await tester.pumpAndSettle();
      final action = find.byKey(const Key('edit-request'));
      expect(action, findsOneWidget);
      final button = tester.widget(action);
      final enabled = button is IconButton
          ? button.onPressed != null
          : (button as TextButton).onPressed != null;
      expect(enabled, state == 'quoted');
      expect(tester.takeException(), isNull);
    });
  }

  for (final selected in ['offer-a', 'offer-b']) {
    testWidgets('offer update context follows only its own offer: $selected',
        (tester) async {
      final repository = _MockChatRepository();
      when(() => repository.startChatFromOffer(selected))
          .thenAnswer((_) async => Right('chat-$selected'));
      Uri? opened;
      final offers = [
        for (final id in ['offer-a', 'offer-b'])
          ChatConversation(
              id: id,
              threadId: 'request-1',
              offerId: id,
              participantName: id,
              lastMessage: '',
              unreadCount: 0,
              lastMessageAt: DateTime.utc(2026),
              hasQuote: true,
              offerStatus: 'SENT',
              price: 50)
      ];
      await tester.pumpWidget(subject(
          repository: repository,
          threads: [thread('request-1')],
          role: UserRole.consumer,
          conversations: offers,
          updatedOfferId: 'offer-a',
          onChatOpened: (uri) => opened = uri));
      await tester.pumpAndSettle();
      final card = find.byKey(ValueKey('offer-$selected'));
      await tester.scrollUntilVisible(card, 200,
          scrollable: find.byType(Scrollable).first);
      final openOffer = find.descendant(
          of: card,
          matching: find.widgetWithText(ElevatedButton, 'Ver cotización'));
      await tester.ensureVisible(openOffer);
      await tester.pumpAndSettle();
      await tester.tap(openOffer);
      await tester.pumpAndSettle();
      expect(opened!.path, '/chats/chat-$selected');
      expect(opened!.queryParameters['offerUpdated'],
          selected == 'offer-a' ? 'offer-a' : null);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('never substitutes another request for a missing deep link',
      (tester) async {
    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(repository: repository, threads: [thread('other-request')]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Solicitud no disponible'), findsOneWidget);
    expect(
      find.text('Puede haber expirado, sido cerrada o ya no estar disponible.'),
      findsOneWidget,
    );
    expect(find.text('Volver a solicitudes'), findsOneWidget);
    expect(
      tester
          .getSize(
            find.widgetWithText(OutlinedButton, 'Volver a solicitudes'),
          )
          .height,
      greaterThanOrEqualTo(48),
    );
    expect(find.text('Toyota Corolla'), findsNothing);
    expect(find.text('INICIAR CHAT CON EL CLIENTE'), findsNothing);
    verifyNever(
      () => repository.createQuote(
        threadId: any(named: 'threadId'),
        searchMatchId: any(named: 'searchMatchId'),
        price: any(named: 'price'),
        deliveryCost: any(named: 'deliveryCost'),
        brand: any(named: 'brand'),
        photoPath: any(named: 'photoPath'),
      ),
    );
  });

  testWidgets('loads a new request detail independently from a stale list',
      (tester) async {
    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [thread('request-1')],
        listThreads: const [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(find.text('Solicitud no disponible'), findsNothing);
  });

  testWidgets('store detail presents catch-all intent and root in semantics',
      (tester) async {
    final repository = _MockChatRepository();
    final request = thread(
      'request-1',
      subcategory: 'Otro',
      subcategoryIsCatchAll: true,
      categoryName: 'Electricidad',
    );

    await tester.pumpWidget(
      subject(repository: repository, threads: [request]),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Electricidad › Sin categoría exacta — ver descripción'),
      findsOneWidget,
    );
    expect(find.text('Otro'), findsNothing);
    expect(
      tester.getSemantics(find.byKey(const Key('request-photo-hero'))).label,
      contains(
        'Resumen de la solicitud de Electricidad › '
        'Sin categoría exacta — ver descripción',
      ),
    );
  }, semanticsEnabled: true);

  testWidgets('request detail exposes loading before rendering data',
      (tester) async {
    final repository = _MockChatRepository();
    final completer = Completer<ChatThread?>();
    final request = thread('request-1');

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [request],
        loadDetail: () => completer.future,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('request-detail-loading')), findsOneWidget);

    completer.complete(request);
    await tester.pumpAndSettle();

    expect(find.text('Toyota Corolla'), findsOneWidget);
  });

  testWidgets('missing deep link returns to the requests tab with its menu',
      (tester) async {
    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(repository: repository, threads: const []),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Volver a solicitudes'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-shell')), findsOneWidget);
    expect(find.byKey(const Key('main-menu')), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('home-shell'))),
    );
    expect(container.read(homeTabProvider), MainNavigationTab.requests);
  });

  testWidgets('request detail error keeps a retry path', (tester) async {
    final repository = _MockChatRepository();
    var attempts = 0;
    final request = thread('request-1');

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [request],
        loadDetail: () async {
          attempts += 1;
          if (attempts == 1) throw Exception('network');
          return request;
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No pudimos cargar la solicitud'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('submits the start-chat inquiry only once while pending',
      (tester) async {
    final repository = _MockChatRepository();
    final completer = Completer<Either<Failure, ChatConversation>>();
    when(
      () => repository.createQuote(
        threadId: any(named: 'threadId'),
        searchMatchId: any(named: 'searchMatchId'),
        price: any(named: 'price'),
        deliveryCost: any(named: 'deliveryCost'),
        brand: any(named: 'brand'),
        photoPath: any(named: 'photoPath'),
      ),
    ).thenAnswer((_) => completer.future);

    await tester.pumpWidget(
      subject(repository: repository, threads: [thread('request-1')]),
    );
    await tester.pumpAndSettle();

    final action = find.text('INICIAR CHAT CON EL CLIENTE');
    await tester.tap(action);
    await tester.tap(action);

    verify(
      () => repository.createQuote(
        threadId: 'request-1',
        searchMatchId: 'match-1',
        price: null,
        deliveryCost: null,
        brand: null,
        photoPath: null,
      ),
    ).called(1);

    completer.complete(Right(inquiry('conversation-1')));
    await tester.pumpAndSettle();
    expect(find.text('Chat abierto'), findsOneWidget);
  });

  testWidgets('a stale sold request blocks chat and refreshes its detail',
      (tester) async {
    final repository = _MockChatRepository();
    final options = RequestOptions(path: '/offers');
    final failure = ErrorMapper.map(DioException.badResponse(
      statusCode: 409,
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: 409,
        data: const {
          'message': 'Search request is not OPEN',
          'data': {'reason': 'SEARCH_REQUEST_SOLD'},
        },
      ),
    ));
    when(() => repository.createQuote(
          threadId: any(named: 'threadId'),
          searchMatchId: any(named: 'searchMatchId'),
          price: any(named: 'price'),
          deliveryCost: any(named: 'deliveryCost'),
          brand: any(named: 'brand'),
          photoPath: any(named: 'photoPath'),
        )).thenAnswer((_) async => Left(failure));
    var detailLoads = 0;
    var listLoads = 0;
    await tester.pumpWidget(subject(
      repository: repository,
      threads: [thread('request-1')],
      loadDetail: () async {
        detailLoads++;
        return thread('request-1'); // stale data must not re-enable the action
      },
      onLoadStoreList: () => listLoads++,
    ));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatThreadDetailPage)));
    final listSubscription =
        container.listen(storeSalesRequestsProvider, (_, __) {});
    await tester.pumpAndSettle();
    expect(listLoads, 1);
    await tester.tap(find.text('INICIAR CHAT CON EL CLIENTE'));
    await tester.pumpAndSettle();

    expect(find.text('Esta solicitud ya fue vendida por otra tienda.'),
        findsOneWidget);
    expect(find.text('Solicitud vendida'), findsOneWidget);
    expect(
        find.text(
            'Inicia el chat para consultar al cliente o preparar tu cotización.'),
        findsNothing);
    expect(find.text('INICIAR CHAT CON EL CLIENTE'), findsNothing);
    expect(find.text('Chat abierto'), findsNothing);
    expect(detailLoads, 2);
    expect(listLoads, 2);
    listSubscription.close();
    await tester.tap(find.text('Volver a solicitudes'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-shell')), findsOneWidget);
  });

  testWidgets('a closed request never offers to create a chat', (tester) async {
    final repository = _MockChatRepository();
    await tester.pumpWidget(subject(
      repository: repository,
      threads: [thread('request-1', isOpen: false)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('Esta solicitud ya no está disponible.'), findsOneWidget);
    expect(find.text('INICIAR CHAT CON EL CLIENTE'), findsNothing);
    expect(find.text('Solicitud vendida'), findsNothing);
  });

  testWidgets('server detail identifies a sold request before any chat attempt',
      (tester) async {
    final repository = _MockChatRepository();
    final sold = ChatThreadModel.fromJson(const {
      'id': 'request-1',
      'title': 'Toyota Corolla',
      'requestType': 'spareParts',
      'createdAt': '2026-09-01T00:00:00Z',
      'requestStatus': 'CLOSED',
      'soldByAnotherStore': true,
    });
    final detail = Completer<ChatThread?>();
    var listLoads = 0;
    await tester.pumpWidget(subject(
      repository: repository,
      threads: [sold],
      loadDetail: () => detail.future,
      onLoadStoreList: () => listLoads++,
    ));
    final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatThreadDetailPage)));
    final subscription =
        container.listen(storeSalesRequestsProvider, (_, __) {});
    await tester.pump();
    expect(listLoads, 1);
    detail.complete(sold);
    await tester.pumpAndSettle();
    expect(listLoads, 2);
    subscription.close();
    expect(find.text('Esta solicitud ya fue vendida por otra tienda.'),
        findsOneWidget);
    expect(find.text('INICIAR CHAT CON EL CLIENTE'), findsNothing);
  });

  testWidgets('an expired inquiry cannot continue a stale chat',
      (tester) async {
    await tester
        .pumpWidget(subject(repository: _MockChatRepository(), threads: [
      thread('request-1',
          isExpired: true,
          isInquiry: true,
          conversationId: 'conversation-1',
          hasOffer: true),
    ]));
    await tester.pumpAndSettle();
    expect(find.text('Esta solicitud ya expiró.'), findsOneWidget);
    expect(find.text('CONTINUAR CONSULTA'), findsNothing);
  });

  testWidgets('a store own purchase stays accessible after the request closes',
      (tester) async {
    await tester
        .pumpWidget(subject(repository: _MockChatRepository(), threads: [
      thread('request-1',
          isOpen: false,
          hasOffer: true,
          offerStatus: 'BOUGHT',
          offerPrice: 100),
    ]));
    await tester.pumpAndSettle();
    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(find.text('Solicitud no disponible'), findsNothing);
    expect(find.text('Solicitud vendida'), findsNothing);
  });

  testWidgets('a network failure allows another chat attempt', (tester) async {
    final repository = _MockChatRepository();
    var attempts = 0;
    when(() => repository.createQuote(
          threadId: any(named: 'threadId'),
          searchMatchId: any(named: 'searchMatchId'),
          price: any(named: 'price'),
          deliveryCost: any(named: 'deliveryCost'),
          brand: any(named: 'brand'),
          photoPath: any(named: 'photoPath'),
        )).thenAnswer((_) async {
      attempts++;
      return attempts == 1
          ? const Left(NetworkFailure())
          : Right(inquiry('conversation-1'));
    });
    await tester.pumpWidget(
        subject(repository: repository, threads: [thread('request-1')]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INICIAR CHAT CON EL CLIENTE'));
    await tester.pumpAndSettle();
    expect(find.text('Solicitud vendida'), findsNothing);
    final action =
        find.widgetWithText(ElevatedButton, 'INICIAR CHAT CON EL CLIENTE');
    expect(tester.widget<ElevatedButton>(action).onPressed, isNotNull);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Chat abierto'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 700),
    const Size(430, 932),
    const Size(700, 320)
  ]) {
    testWidgets(
        'sold notice supports ${size.width} width, large text and safe areas',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final sold = ChatThreadModel.fromJson(const {
        'id': 'request-1',
        'title': 'Toyota Corolla',
        'requestType': 'spareParts',
        'createdAt': '2026-09-01T00:00:00Z',
        'requestStatus': 'CLOSED',
        'soldByAnotherStore': true,
      });
      await tester.pumpWidget(subject(
        repository: _MockChatRepository(),
        threads: [sold],
        textScaler: const TextScaler.linear(2),
        safeAreaPadding: const EdgeInsets.only(top: 32, bottom: 24),
      ));
      await tester.pumpAndSettle();
      final button =
          find.widgetWithText(OutlinedButton, 'Volver a solicitudes');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      expect(
          tester.getRect(button).bottom, lessThanOrEqualTo(size.height - 24));
      expect(find.text('Esta solicitud ya fue vendida por otra tienda.'),
          findsOneWidget);
      expect(find.text('INICIAR CHAT CON EL CLIENTE'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('existing inquiry continues chat and never looks quoted',
      (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [
          thread(
            'request-1',
            hasOffer: true,
            isInquiry: true,
            matchState: 'INQUIRING',
            offerStatus: 'INQUIRY',
            conversationId: 'conversation-1',
          ),
        ],
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CONTINUAR CONSULTA'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('continue-inquiry-button'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(find.textContaining('COTIZACIÓN ENVIADA'), findsNothing);
    expect(find.textContaining('Ya enviaste una cotización'), findsNothing);
    expect(find.text('INICIAR CHAT CON EL CLIENTE'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(
      find.byKey(const Key('continue-inquiry-button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('continue-inquiry-button')));
    await tester.pumpAndSettle();

    expect(find.text('Chat abierto'), findsOneWidget);
    verifyNever(
      () => repository.createQuote(
        threadId: any(named: 'threadId'),
        searchMatchId: any(named: 'searchMatchId'),
        price: any(named: 'price'),
        deliveryCost: any(named: 'deliveryCost'),
        brand: any(named: 'brand'),
        photoPath: any(named: 'photoPath'),
      ),
    );
  });

  testWidgets('formal quote keeps its quoted confirmation', (tester) async {
    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [
          thread(
            'request-1',
            hasOffer: true,
            matchState: 'QUOTED',
            offerStatus: 'SENT',
            offerPrice: 125,
            conversationId: 'conversation-1',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('COTIZACIÓN ENVIADA (\$125.00)'), findsOneWidget);
    expect(find.text('CONTINUAR CONSULTA'), findsNothing);
  });

  testWidgets('does not show a generic car when the request has no photo',
      (tester) async {
    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(repository: repository, threads: [thread('request-1')]),
    );
    await tester.pumpAndSettle();

    expect(
      find.image(const AssetImage('assets/images/header_car.png')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('request-no-photo-background')),
      findsOneWidget,
    );
  });

  testWidgets('shows only the photo uploaded with the request', (tester) async {
    const photoUrl = 'https://example.com/request-photo.jpg';
    final repository = _MockChatRepository();

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [thread('request-1', fotoUrl: photoUrl)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.image(const NetworkImage(photoUrl)), findsNWidgets(2));
    expect(
      find.image(const AssetImage('assets/images/header_car.png')),
      findsNothing,
    );
  });

  testWidgets('uses the first ordered photo as the reachable hero cover',
      (tester) async {
    const first = 'http://localhost:3000/uploads/requests/first.jpg';
    final repository = _MockChatRepository();
    await tester.pumpWidget(subject(repository: repository, threads: [
      thread('request-1',
          fotoUrl: 'https://example.com/old-cover.jpg',
          photoUrls: [first, 'https://example.com/second.jpg']),
    ]));
    await tester.pumpAndSettle();

    expect(
        find.descendant(
            of: find.byKey(const Key('request-photo-hero')),
            matching: find.image(NetworkImage(resolveMediaUrl(first)!))),
        findsOneWidget);
    expect(find.image(const NetworkImage('https://example.com/old-cover.jpg')),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('places request text over the photo hero and offers filter below',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MockChatRepository();
    final offer = ChatConversation(
      id: 'offer-1',
      threadId: 'request-1',
      participantName: 'Repuestos Central',
      lastMessage: 'Disponible',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026, 8, 25),
      hasQuote: true,
      price: 32,
      distanceKm: 5.8,
    );

    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [
          thread(
            'request-1',
            details: 'Preferiblemente marca CBK.',
            partType: 'ORIGINAL',
            vehicleYear: 2026,
          ),
        ],
        role: UserRole.consumer,
        conversations: [offer],
        safeAreaPadding: const EdgeInsets.only(top: 59, bottom: 34),
      ),
    );
    await tester.pumpAndSettle();

    final hero = find.byKey(const Key('request-photo-hero'));
    final filter = find.byKey(const Key('conversation-sort-filter'));
    expect(hero, findsOneWidget);
    expect(tester.getTopLeft(hero).dy, 0);
    expect(
      tester.getTopLeft(find.byTooltip('Volver')).dy,
      greaterThanOrEqualTo(59),
    );
    expect(
      find.descendant(
        of: hero,
        matching: find.text('Preferiblemente marca CBK.'),
      ),
      findsOneWidget,
    );
    expect(filter, findsOneWidget);
    expect(tester.getTopLeft(filter).dy,
        greaterThan(tester.getBottomLeft(hero).dy));
    expect(find.text('Ofertas recibidas'), findsNothing);
    expect(find.text('Recientes'), findsOneWidget);
    expect(find.text('Mejor precio'), findsOneWidget);
    expect(find.text('Más cercanos'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('conversation-sort-recent-selected')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('conversation-sort-priceAsc-idle')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('conversation-sort-priceAsc-selected')),
      findsOneWidget,
    );
  });

  testWidgets('supports a small phone and enlarged text without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MockChatRepository();
    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [
          thread(
            'request-1',
            details:
                'Busco pastillas silenciosas y resistentes para uso diario en ciudad.',
            partType: 'PERFORMANCE',
            vehicleYear: 2026,
          ),
        ],
        role: UserRole.consumer,
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('request-photo-hero')), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const Key('conversation-sort-filter')), 160,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('conversation-sort-filter')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the hero operable in phone landscape', (tester) async {
    tester.view.physicalSize = const Size(700, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MockChatRepository();
    await tester.pumpWidget(
      subject(
        repository: repository,
        threads: [
          thread(
            'request-1',
            details: 'Preferiblemente marca CBK.',
            partType: 'ORIGINAL',
            vehicleYear: 2026,
          ),
        ],
        role: UserRole.consumer,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Volver'), findsOneWidget);
    expect(find.byKey(const Key('request-photo-hero')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

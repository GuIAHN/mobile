import 'package:guiautomotriz_mobile/core/notifications/notification_provider.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/active_offer_header_card.dart';
import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/service_type.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/providers/current_user_provider.dart';
import 'package:guiautomotriz_mobile/core/services/socket_service.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_conversation_model.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/repositories/chat_repository.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/pages/chat_conversation_page.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photo_image.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

class _Repository extends Mock implements ChatRepository {}

class _Socket extends Mock implements SocketService {}

void main() {
  setUpAll(qa.loadQaFonts);
  late _Repository repository;
  late _Socket socket;
  late ValueNotifier<double> keyboard;
  late GlobalKey captureKey;
  final photos = List.generate(5, (i) => '/uploads/requests/photo-$i.jpg');

  ChatThread request(
          {List<String>? urls, String status = 'INQUIRY', bool? canEdit}) =>
      ChatThread(
        id: 'request',
        title: 'Chevrolet C-20',
        requestType: ServiceType.spareParts,
        unreadCount: 0,
        conversationCount: 1,
        lastActivityAt: DateTime.utc(2026),
        photoUrls: urls ?? photos,
        details: 'Cárter',
        hasOffer: true,
        offerId: 'offer',
        offerStatus: status,
        canEditQuote: canEdit,
      );

  setUp(() {
    repository = _Repository();
    socket = _Socket();
    keyboard = ValueNotifier(0);
    captureKey = GlobalKey();
    when(() => repository.getConversationDetails('conversation'))
        .thenAnswer((_) async => Right(ChatConversationModel.fromJson(const {
              'id': 'conversation',
              'searchRequestId': 'request',
              'offerId': 'offer',
              'offerStatus': 'INQUIRY',
              'searchMatchId': 'match',
              'participantName': 'UC-6FABAA',
              'hasQuote': true,
              'vehicleTitle': 'Chevrolet C-20 2026',
              'requestDetails': 'Cárter',
              'subcategoryName': 'Motor',
              'sparePhotoUrl': '/uploads/offers/not-the-request.jpg',
            })));
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer((_) async => Right(request()));
    when(() => repository.getMessages('conversation'))
        .thenAnswer((_) async => const Right([]));
    when(() => repository.markAsRead('conversation'))
        .thenAnswer((_) async => const Right(null));
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onMessage).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());
  });
  tearDown(() => keyboard.dispose());

  Future<void> open(WidgetTester tester,
      {double scale = 1,
      UserRole role = UserRole.store,
      bool dismissRequestNotice = true}) async {
    await tester.pumpWidget(RepaintBoundary(
        key: captureKey,
        child: ProviderScope(
          overrides: [
            currentRoleProvider.overrideWithValue(role),
            currentUserProvider.overrideWithValue(null),
            chatRepositoryProvider.overrideWithValue(repository),
            socketServiceProvider.overrideWithValue(socket),
          ],
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              builder: (context, child) => ValueListenableBuilder<double>(
                    valueListenable: keyboard,
                    builder: (_, inset, __) => MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                            disableAnimations: true,
                            textScaler: TextScaler.linear(scale),
                            padding: EdgeInsets.only(
                                top: 44, bottom: inset > 0 ? 0 : 34),
                            viewPadding:
                                const EdgeInsets.only(top: 44, bottom: 34),
                            viewInsets: EdgeInsets.only(bottom: inset)),
                        child: child!),
                  ),
              home: const ChatConversationPage(conversationId: 'conversation')),
        )));
    await tester.pumpAndSettle();
    if (dismissRequestNotice &&
        find
            .byKey(const Key('request-changed-entry-notice'))
            .evaluate()
            .isNotEmpty) {
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
    }
  }

  void sentOffer({bool changed = true, List<String> offerPhotos = const []}) {
    when(() => repository.getConversationDetails('conversation'))
        .thenAnswer((_) async => Right(ChatConversationModel.fromJson({
              'id': 'conversation',
              'searchRequestId': 'request',
              'offerId': 'offer',
              'offerStatus': 'SENT',
              'hasQuote': true,
              'participantName': 'UC-6FABAA',
              'quantity': 2,
              'price': 40,
              'unitPrice': 20,
              'deliveryCost': 3,
              'hasDelivery': true,
              'vehicleTitle': 'Chevrolet C-20 2026',
              'subcategoryName': 'Motor',
              'requestDetails': 'Cárter para Chevrolet C-20',
              'offerMessage': 'Entrega hoy',
              'partType': 'ORIGINAL',
              'requestChangedSinceQuote': changed,
              'sparePhotoUrls': offerPhotos,
            })));
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer((_) async => Right(request(status: 'SENT', canEdit: true)));
  }

  for (final role in [UserRole.store, UserRole.consumer]) {
    testWidgets('request change is announced once on entering the $role chat',
        (tester) async {
      sentOffer();
      await open(tester, role: role, dismissRequestNotice: false);
      final container = ProviderScope.containerOf(
          tester.element(find.byType(ChatConversationPage)));
      if (role.isStore) {
        expect(find.byKey(const Key('request-changed-entry-notice')),
            findsOneWidget);
        expect(
            find.text(
                'El cliente modificó la solicitud del repuesto. Revisa los cambios para decidir si debes actualizar tu cotización.'),
            findsOneWidget);
        await tester.tap(find.text('Entendido'));
        await tester.pumpAndSettle();
      } else {
        final notifications = container.read(notificationProvider);
        expect(notifications, hasLength(1));
        expect(notifications.single.message,
            contains('Actualizaste la solicitud'));
      }
      expect(find.text('Cotizado antes de tu último cambio'), findsNothing);
      expect(find.text('El cliente cambió la solicitud; revisa tu cotización'),
          findsNothing);
      container.read(notificationProvider.notifier).dismissAll();
      container.invalidate(chatConversationDetailsProvider('conversation'));
      await tester.pumpAndSettle();
      expect(container.read(notificationProvider), isEmpty);
      expect(
          find.byKey(const Key('request-changed-entry-notice')), findsNothing);
      if (!role.isStore) {
        expect(find.byKey(const Key('edit-offer-button')), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'subtle edit action fits in the chat header at $width and $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        sentOffer();
        await open(tester, scale: scale);
        final edit = find.byKey(const Key('edit-offer-button'));
        expect(find.ancestor(of: edit, matching: find.byType(AppBar)),
            findsOneWidget);
        expect(
            find.descendant(
                of: find.byType(ActiveOfferHeaderCard), matching: edit),
            findsNothing);
        expect(find.descendant(of: edit, matching: find.byType(Icon)),
            findsNothing);
        expect(tester.widget<TextButton>(edit).onPressed, isNotNull);
        expect(tester.getSize(edit).shortestSide, greaterThanOrEqualTo(48));
        expect(tester.getRect(edit).right, lessThanOrEqualTo(width));
        expect(tester.takeException(), isNull);
        await qa.capture(
            tester, captureKey, 'chat-edit-header-$width-${scale}x');
      });
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'offer details open in a modal without growing the chat at $width and $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        sentOffer(changed: false, offerPhotos: photos);
        await open(tester, scale: scale);
        final toggle = find.byKey(const Key('view-offer-details'));
        final gallery = find.byKey(const Key('offer-photos-gallery'));
        final card = find.byType(ActiveOfferHeaderCard);
        expect(find.text('Ver detalle'), findsOneWidget);
        expect(gallery, findsNothing);
        final collapsedHeight = tester.getSize(card).height;
        if (width == 430 && scale == 1) {
          expect(collapsedHeight, lessThanOrEqualTo(140));
        }
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        expect(tester.getSize(toggle).shortestSide, greaterThanOrEqualTo(48));
        await qa.capture(
            tester, captureKey, 'chat-offer-photos-collapsed-$width-${scale}x');
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(gallery, findsOneWidget);
        expect(find.text('FOTOS DE TU OFERTA'), findsNothing);
        expect(tester.getSize(card).height, closeTo(collapsedHeight, 1));
        final photo = find.descendant(
            of: gallery, matching: find.bySemanticsLabel('Ver foto 1 de 5'));
        await tester.ensureVisible(photo);
        await tester.pumpAndSettle();
        await qa.capture(
            tester, captureKey, 'chat-offer-photos-expanded-$width-${scale}x');
        await tester.tap(photo);
        await tester.pumpAndSettle();
        expect(find.text('Foto 1 de 5'), findsOneWidget);
        for (var i = 1; i < 5; i++) {
          await tester.tap(find.byTooltip('Foto siguiente'));
          await tester.pumpAndSettle();
        }
        expect(find.text('Foto 5 de 5'), findsOneWidget);
        await tester.tap(find.byTooltip('Cerrar fotos'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Cerrar detalle'));
        await tester.pumpAndSettle();
        expect(gallery, findsNothing);
        expect(tester.getSize(card).height, closeTo(collapsedHeight, 1));
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final width in [320.0, 430.0]) {
    testWidgets('request change notice is fully readable at $width and 2x text',
        (tester) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      sentOffer();
      await open(tester, scale: 2, dismissRequestNotice: false);
      expect(find.byKey(const Key('request-changed-entry-notice')),
          findsOneWidget);
      await tester.ensureVisible(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(
          tester
              .getSize(find.widgetWithText(TextButton, 'Entendido'))
              .shortestSide,
          greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
      await qa.capture(tester, captureKey, 'request-change-dialog-$width');
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(
          find.byKey(const Key('request-changed-entry-notice')), findsNothing);
    });
  }

  testWidgets(
      'a sent quote can edit photos without repricing and reloads the server response',
      (tester) async {
    final data = <String, dynamic>{
      'id': 'conversation',
      'searchRequestId': 'request',
      'offerId': 'offer',
      'offerStatus': 'SENT',
      'hasQuote': true,
      'quantity': 2,
      'price': 50,
      'unitPrice': 25,
      'hasDelivery': true,
      'sparePhotoUrls': photos,
      'requestChangedSinceQuote': true
    };
    when(() => repository.getConversationDetails('conversation'))
        .thenAnswer((_) async => Right(ChatConversationModel.fromJson(data)));
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer((_) async => Right(request(status: 'SENT', canEdit: true)));
    Map<Symbol, dynamic>? saved;
    when(() => repository.quoteOffer(
        offerId: 'offer',
        price: any(named: 'price'),
        unitPrice: any(named: 'unitPrice'),
        updateDeliveryCost: any(named: 'updateDeliveryCost'),
        deliveryCost: any(named: 'deliveryCost'),
        brand: any(named: 'brand'),
        photoPath: any(named: 'photoPath'),
        sparePhotoUrls: any(named: 'sparePhotoUrls'),
        message: any(named: 'message'))).thenAnswer((invocation) async {
      saved = invocation.namedArguments;
      data['sparePhotoUrls'] = saved![#sparePhotoUrls];
      return const Right(null);
    });
    await open(tester);
    final edit = find.byKey(const Key('edit-offer-button'));
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    final remove = find.byTooltip('Eliminar foto 5');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('GUARDAR CAMBIOS'));
    await tester.tap(find.text('GUARDAR CAMBIOS'));
    await tester.pumpAndSettle();
    expect(saved![#unitPrice], isNull);
    expect(saved![#updateDeliveryCost], isFalse);
    expect(saved![#sparePhotoUrls], photos.take(4));
    expect(find.text('Editar oferta'), findsOneWidget);
    final detail = ProviderScope.containerOf(
            tester.element(find.byType(ChatConversationPage)))
        .read(chatConversationDetailsProvider('conversation'))
        .requireValue;
    expect(detail.offerPhotos, photos.take(4));
    expect(detail.requestChangedSinceQuote, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ACCEPTED does not enable editing against an explicit false action',
      (tester) async {
    when(() => repository.getConversationDetails('conversation'))
        .thenAnswer((_) async => Right(ChatConversationModel.fromJson(const {
              'id': 'conversation',
              'searchRequestId': 'request',
              'offerId': 'offer',
              'offerStatus': 'ACCEPTED',
              'hasQuote': true,
              'price': 50
            })));
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer(
            (_) async => Right(request(status: 'ACCEPTED', canEdit: false)));
    await open(tester);
    expect(find.byKey(const Key('edit-offer-button')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a fresh store chat loads all request photos and its cover',
      (tester) async {
    await open(tester);
    verify(() => repository.getRequestDetail('request', role: UserRole.store))
        .called(1);
    final cover =
        tester.widget<RequestPhotoImage>(find.byType(RequestPhotoImage).first);
    expect(cover.url, endsWith(photos.first));
    expect(find.byKey(const Key('view-request-photos')), findsNothing);
    final view = find.bySemanticsLabel('Ver fotos de la solicitud');
    await tester.ensureVisible(view);
    await tester.tap(view);
    await tester.pumpAndSettle();
    expect(find.text('Foto 1 de 5'), findsOneWidget);
    for (var i = 1; i < 5; i++) {
      await tester.tap(find.byTooltip('Foto siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Foto ${i + 1} de 5'), findsOneWidget);
    }
    final images =
        tester.widgetList<RequestPhotoImage>(find.byType(RequestPhotoImage));
    expect(images.any((image) => image.url == photos.last), isTrue);
    await tester.tap(find.byTooltip('Cerrar fotos'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Ver fotos de la solicitud'));
    await tester.pumpAndSettle();
    expect(find.text('Foto 1 de 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, semanticsEnabled: true);

  testWidgets(
      'photo loading, failure and retry leave the message composer available',
      (tester) async {
    final pending = Completer<Either<Failure, ChatThread>>();
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer((_) => pending.future);
    await open(tester);
    expect(find.text('Cargando fotos de la solicitud…'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    pending.complete(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos cargar las fotos de la solicitud.'),
        findsOneWidget);
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer((_) async => Right(request()));
    await tester.ensureVisible(find.text('Reintentar fotos'));
    await tester.tap(find.text('Reintentar fotos'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('view-request-photos')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a request without photos explains the empty state',
      (tester) async {
    when(() => repository.getRequestDetail('request', role: UserRole.store))
        .thenAnswer((_) async => Right(request(urls: [])));
    await open(tester);
    expect(
        find.text('Esta solicitud no tiene fotos adjuntas.'), findsOneWidget);
    expect(find.byKey(const Key('view-request-photos')), findsNothing);
    expect(
        tester
            .widgetList<RequestPhotoImage>(find.byType(RequestPhotoImage))
            .where((image) => image.url.contains('/uploads/requests/')),
        isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'composer stays at the bottom at $width and ${scale}x, including keyboard close',
          (tester) async {
        tester.view.physicalSize = Size(width, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await open(tester, scale: scale);
        final composer = find.byKey(const ValueKey('chat-composer-shell'));
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.focusNode!.hasFocus, isFalse);
        await qa.capture(tester, captureKey, 'store-chat-$width-${scale}x');
        expect(tester.getBottomRight(composer).dy, closeTo(932 - 34, 1));
        expect(tester.getSize(find.byTooltip('Enviar mensaje')).shortestSide,
            greaterThanOrEqualTo(48));
        await tester.tap(find.byType(TextField));
        keyboard.value = 300;
        await tester.pumpAndSettle();
        expect(tester.getBottomRight(composer).dy, closeTo(932 - 300, 1));
        await qa.capture(
            tester, captureKey, 'store-chat-keyboard-$width-${scale}x');
        tester.testTextInput.hide();
        field.focusNode!.unfocus();
        keyboard.value = 0;
        await tester.pumpAndSettle();
        expect(tester.getBottomRight(composer).dy, closeTo(932 - 34, 1));
        expect(tester.takeException(), isNull);
      });
    }
  }
}

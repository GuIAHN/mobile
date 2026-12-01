import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/quote_input_dialog.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photos_controller.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;

void main() {
  setUpAll(qa.loadQaFonts);
  final urls = List.generate(5, (i) => 'https://example.com/offer-$i.jpg');
  ChatConversation offer({bool changed = false}) => ChatConversation(
      id: 'chat',
      threadId: 'request',
      participantName: 'Cliente',
      lastMessage: '',
      unreadCount: 0,
      lastMessageAt: DateTime.utc(2026),
      offerId: 'offer',
      offerStatus: 'SENT',
      hasQuote: true,
      price: 37.05,
      quantity: 3,
      unitPrice: 12.35,
      deliveryCost: 2,
      hasDelivery: true,
      spareBrand: 'Bosch',
      sparePhotoUrls: urls,
      offerMessage: 'Entrega hoy',
      requestChangedSinceQuote: changed);

  late RequestPhotosController photos;
  late GlobalKey captureKey;
  setUp(() {
    captureKey = GlobalKey();
    photos = RequestPhotosController((_) async => 'https://example.com/new.jpg',
        initialUrls: urls, keepRemovedPhotos: true);
  });
  tearDown(() => photos.dispose());

  Future<void> open(
    WidgetTester tester, {
    Future<Failure?> Function(Map<String, dynamic>)? submit,
    bool changed = false,
    double scale = 1,
  }) async {
    await tester.pumpWidget(RepaintBoundary(
        key: captureKey,
        child: MaterialApp(
          theme: AppTheme.light(),
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(scale),
                  padding: const EdgeInsets.only(top: 44, bottom: 34)),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => QuoteInputDialog.show(context, 'Batería',
                          quantity: 3,
                          initialOffer: offer(changed: changed),
                          photosController: photos,
                          onSubmit: submit),
                      child: const Text('Abrir')))),
        )));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('GUARDAR CAMBIOS'));
    await tester.tap(find.text('GUARDAR CAMBIOS'));
    await tester.pumpAndSettle();
  }

  testWidgets('pending or failed uploads never submit a partial set',
      (tester) async {
    final pending = Completer<String>();
    photos.dispose();
    photos = RequestPhotosController((_) => pending.future,
        initialUrls: urls.take(4), keepRemovedPhotos: true);
    final upload = photos.add(XFile.fromData(
        Uint8List.fromList([255, 216, 255, 0]),
        name: 'new.jpg'));
    var calls = 0;
    await open(tester, submit: (_) async {
      calls++;
      return null;
    });
    final saveButton = find.widgetWithText(ElevatedButton, 'GUARDAR CAMBIOS');
    expect(tester.widget<ElevatedButton>(saveButton).onPressed, isNull);
    pending.completeError(StateError('offline'));
    await upload;
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(saveButton).onPressed, isNull);
    expect(calls, 0);
    expect(photos.photos.take(4).map((photo) => photo.url), urls.take(4));
    photos.remove(photos.photos.last);
    await tester.pumpAndSettle();
    await save(tester);
    expect(calls, 1);
  });

  testWidgets(
      'photo-only edit of a stale quote preserves pricing and sends only the ordered replacement',
      (tester) async {
    Map<String, dynamic>? patch;
    await open(tester, changed: true, submit: (value) async {
      patch = value;
      return null;
    });
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.text('CONFIRMAR PRECIO'), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'CONFIRMAR PRECIO'))
            .onPressed,
        isNotNull);
    photos.remove(photos.photos.first);
    await tester.pumpAndSettle();
    await save(tester);
    expect(patch,
        {'updateDeliveryCost': false, 'sparePhotoUrls': urls.skip(1).toList()});
    expect(find.byType(QuoteInputDialog), findsNothing);
  });

  testWidgets(
      'clear all sends an empty list while brand-only changes omit photos and price',
      (tester) async {
    Map<String, dynamic>? patch;
    await open(tester, submit: (value) async {
      patch = value;
      return const NetworkFailure();
    });
    for (final photo in photos.photos) {
      photos.remove(photo);
    }
    await tester.pumpAndSettle();
    await save(tester);
    expect(patch, {'updateDeliveryCost': false, 'sparePhotoUrls': <String>[]});
    for (final photo in photos.removedPhotos) {
      photos.restore(photo);
    }
    await tester.ensureVisible(find.byKey(const Key('quote-brand')));
    await tester.enterText(find.byKey(const Key('quote-brand')), 'Denso');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await save(tester);
    expect(patch, {'updateDeliveryCost': false, 'brand': 'Denso'});
  });

  testWidgets(
      'accepting the changed request explicitly sends the same unit price',
      (tester) async {
    Map<String, dynamic>? patch;
    await open(tester, changed: true, submit: (value) async {
      patch = value;
      return null;
    });
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.ensureVisible(find.text('CONFIRMAR PRECIO'));
    await tester.tap(find.text('CONFIRMAR PRECIO'));
    await tester.pumpAndSettle();
    expect(patch, {'unitPrice': 12.35, 'updateDeliveryCost': false});
  });

  testWidgets('editing the amount confirms the new price without a checkbox',
      (tester) async {
    Map<String, dynamic>? patch;
    await open(tester, changed: true, submit: (value) async {
      patch = value;
      return null;
    });
    final price = find.bySemanticsLabel('Precio por unidad en dólares');
    await tester.ensureVisible(price);
    await tester.enterText(
        find.descendant(of: price, matching: find.byType(TextField)), '15.50');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    await save(tester);
    expect(patch, {'unitPrice': 15.50, 'updateDeliveryCost': false});
  });

  testWidgets(
      'a failed save keeps the draft; a purchase conflict locks it without showing success',
      (tester) async {
    var calls = 0;
    await open(tester, submit: (_) async {
      calls++;
      return calls == 1
          ? const NetworkFailure()
          : const RequestUnavailableFailure(RequestUnavailableReason.closed);
    });
    photos.remove(photos.photos.last);
    await tester.pumpAndSettle();
    await save(tester);
    expect(find.byType(QuoteInputDialog), findsOneWidget);
    expect(photos.urls, urls.take(4));
    await save(tester);
    expect(find.byType(QuoteInputDialog), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'GUARDAR CAMBIOS'))
            .onPressed,
        isNull);
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending save prevents duplicate submission and closing',
      (tester) async {
    final pending = Completer<Failure?>();
    var calls = 0;
    await open(tester, submit: (_) {
      calls++;
      return pending.future;
    });
    photos.remove(photos.photos.last);
    await tester.pumpAndSettle();
    await save(tester);
    expect(
        tester
            .widget<IconButton>(find.byKey(const Key('close-quote-sheet')))
            .onPressed,
        isNull);
    expect(calls, 1);
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(QuoteInputDialog), findsNothing);
  });

  for (final width in [320.0, 430.0]) {
    testWidgets('editor fits $width at 2x text with five photos and safe areas',
        (tester) async {
      tester.view.physicalSize = Size(width, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, scale: 2, changed: true);
      await tester.ensureVisible(find.byKey(const Key('quote-brand')));
      expect(tester.takeException(), isNull);
      await qa.capture(tester, captureKey, 'offer-editor-$width');
      photos.remove(photos.photos.last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('GUARDAR CAMBIOS'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await qa.capture(tester, captureKey, 'offer-editor-photos-$width');
    });
  }
}

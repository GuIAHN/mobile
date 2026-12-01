import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/network/api_endpoints.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_conversation_model.dart';
import 'package:guiautomotriz_mobile/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/create_quote_usecase.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/quote_offer_usecase.dart';

class _Client extends Mock implements DioClient {}

void main() {
  final photos = List.generate(5, (i) => 'https://example.com/offer-$i.jpg');
  late _Client client;
  late ChatRemoteDataSource remote;
  late ChatRepositoryImpl repository;
  setUp(() {
    client = _Client();
    remote = ChatRemoteDataSource(client, () => 'store');
    repository = ChatRepositoryImpl(
        remoteDataSource: remote, getCurrentRole: () => UserRole.store);
  });

  test(
      'creates through every layer with five URLs and no duplicate uploads or singular field',
      () async {
    when(() => client.post('offers', data: any(named: 'data'))).thenAnswer(
        (_) async =>
            Response(requestOptions: RequestOptions(path: 'offers'), data: {
              'id': 'offer',
              'conversationId': 'chat',
              'status': 'SENT',
              'createdAt': '2026-11-12T00:00:00Z',
              'quantity': 3,
              'unitPrice': 12.35,
              'price': 37.05,
              'deliveryCost': 2,
              'totalCost': 39.05,
              'sparePhotoUrls': photos,
            }));
    final result = await CreateQuoteUseCase(repository)(
        threadId: 'request',
        searchMatchId: 'match',
        unitPrice: 12.35,
        deliveryCost: 2,
        sparePhotoUrls: photos,
        message: 'Entrega hoy');
    final offer = result.getOrElse(() => throw StateError('create failed'));
    expect(offer.offerPhotos, photos);
    expect(offer.sparePhotoUrl, photos.first);
    final body =
        verify(() => client.post('offers', data: captureAny(named: 'data')))
            .captured
            .single as Map;
    expect(body['sparePhotoUrls'], photos);
    expect(body['message'], 'Entrega hoy');
    expect(body.containsKey('sparePhotoUrl'), isFalse);
    expect(body.containsKey('price'), isFalse);
    verifyNoMoreInteractions(client);
  });

  test(
      'PATCH distinguishes omitted, cleared and replaced photos without repricing',
      () async {
    when(() => client.patch('offers/o', data: any(named: 'data'))).thenAnswer(
        (_) async =>
            Response(requestOptions: RequestOptions(path: 'offers/o')));
    final update = QuoteOfferUseCase(repository);
    await update(offerId: 'o', updateDeliveryCost: false, brand: 'Denso');
    await update(offerId: 'o', updateDeliveryCost: false, sparePhotoUrls: []);
    await update(
        offerId: 'o',
        updateDeliveryCost: false,
        sparePhotoUrls: photos,
        message: 'Entrega mañana');
    final bodies =
        verify(() => client.patch('offers/o', data: captureAny(named: 'data')))
            .captured;
    expect(bodies, [
      {'spareBrand': 'Denso'},
      {'sparePhotoUrls': <String>[]},
      {'sparePhotoUrls': photos, 'message': 'Entrega mañana'}
    ]);
    for (final body in bodies.cast<Map>()) {
      expect(body.containsKey('price'), isFalse);
      expect(body.containsKey('unitPrice'), isFalse);
      expect(body.containsKey('sparePhotoUrl'), isFalse);
    }
    verifyNoMoreInteractions(client);
  });

  test('rejects mixed singular and plural photo transport before mutation',
      () async {
    await expectLater(
        remote.quoteOffer(
            offerId: 'o',
            updateDeliveryCost: false,
            photoPath: '/tmp/a.jpg',
            sparePhotoUrls: photos),
        throwsArgumentError);
    verifyNoMoreInteractions(client);
  });

  for (final canEdit in [true, false]) {
    test(
        'store detail reads snapshots, current version and authoritative action=$canEdit',
        () async {
      final endpoint = ApiEndpoints.storeSearchRequestDetail('request');
      when(() => client.get(endpoint)).thenAnswer((_) async =>
          Response(requestOptions: RequestOptions(path: endpoint), data: {
            'id': 'request',
            'requestStatus': 'OPEN',
            'createdAt': '2026-11-12T00:00:00Z',
            'contentVersion': 3,
            'details': 'Actual',
            'photos': [
              {'url': photos.last, 'position': 0}
            ],
            'actions': {'canEditQuote': canEdit},
            'myOffer': {
              'id': 'offer',
              'status': canEdit ? 'SENT' : 'ACCEPTED',
              'quotedRequestVersion': 2,
              'requestChangedSinceQuote': true,
              'quotedRequest': {
                'details': 'Anterior',
                'photoUrls': photos.take(2).toList()
              },
            },
          }));
      final detail = await remote.getRequestDetail('request', UserRole.store);
      expect(detail.contentVersion, 3);
      expect(detail.quotedRequestVersion, 2);
      expect(detail.quotedRequest!.details, 'Anterior');
      expect(detail.quotedRequest!.photoUrls, photos.take(2));
      expect(detail.requestChangedSinceQuote, isTrue);
      expect(detail.canEditQuote, canEdit);
      expect(detail.photoUrls, [photos.last]);
    });
  }

  test(
      'chat models keep full galleries and change flags through realtime preview copies',
      () {
    final model = ChatConversationModel.fromJson({
      'id': 'chat',
      'sparePhotoUrls': photos,
      'requestChangedSinceQuote': true
    });
    expect(model.offerPhotos, photos);
    expect(
        model
            .withRealtimePreview(
                lastMessage: 'Hola',
                lastMessageIsFromMe: true,
                unreadCount: 0,
                lastMessageAt: DateTime.utc(2026))
            .offerPhotos,
        photos);
    expect(
        model
            .withRealtimePreview(
                lastMessage: 'Hola',
                lastMessageIsFromMe: true,
                unreadCount: 0,
                lastMessageAt: DateTime.utc(2026))
            .requestChangedSinceQuote,
        isTrue);
    expect(
        ChatConversationModel.fromJson(
            const {'id': 'legacy', 'sparePhotoUrl': 'one.jpg'}).offerPhotos,
        ['one.jpg']);
    expect(
        ChatConversationModel.fromJson(const {
          'id': 'clear',
          'sparePhotoUrls': [],
          'sparePhotoUrl': 'old.jpg'
        }).offerPhotos,
        isEmpty);
  });
}

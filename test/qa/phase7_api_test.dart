import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/config/app_config.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/review_target_profile.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/network/token_refresh_coordinator.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/features/auth/data/datasources/profiles_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/home/data/datasources/search_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/reports/data/datasources/reports_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/reviews/data/datasources/reviews_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/data/datasources/store_sellers_remote_datasource.dart';

class _Storage extends Mock implements SecureStorage {}

/// Uses the real Dio interceptors, HTTP transport, datasources and models.
/// Only device keychain storage is replaced; no API responses are mocked.
class _Session {
  _Session(this.id) {
    final storage = _Storage();
    when(storage.getToken).thenAnswer((_) async => access);
    when(storage.getRefreshToken).thenAnswer((_) async => refresh);
    when(() => storage.saveToken(any())).thenAnswer((call) async {
      access = call.positionalArguments.single as String;
    });
    when(() => storage.saveRefreshToken(any())).thenAnswer((call) async {
      refresh = call.positionalArguments.single as String;
    });
    container = ProviderContainer(overrides: [
      secureStorageProvider.overrideWithValue(storage),
    ]);
    client = container.read(dioClientProvider);
  }
  final String id;
  String? access;
  String? refresh;
  late final ProviderContainer container;
  late final DioClient client;
  TokenRefreshCoordinator get credentials =>
      container.read(tokenRefreshCoordinatorProvider);
  Future<void> login(String email, String password) async {
    final response = await client
        .post('auth/login', data: {'email': email, 'password': password});
    access = response.data['accessToken'] as String;
    refresh = response.data['refreshToken'] as String;
    gate.acceptContext(userId: id, role: 'STORE');
  }

  ProfileTransportGate get gate =>
      container.read(profileTransportGateProvider.notifier);
  void close() {
    client.dio.close(force: true);
    container.dispose();
  }
}

Matcher status(int value) => isA<DioException>()
    .having((error) => error.response?.statusCode, 'HTTP status', value);

void main() {
  final fixturePath = Platform.environment['PHASE7_FIXTURE_PATH'];
  final enabled = fixturePath != null;
  late Map<String, dynamic> fixture;
  late _Session store;
  late _Session buyer;
  late _Session dual;
  setUpAll(() async {
    if (!enabled) return;
    final base = Uri.parse(AppConfig.apiBaseUrl);
    // A typo must never run these mutating tests against a user's environment.
    if (base.host != '127.0.0.1' || base.port != 3407 || base.path != '/api/') {
      throw StateError('Phase 7 requires isolated http://127.0.0.1:3407/api/');
    }
    fixture = jsonDecode(await File(fixturePath).readAsString())
        as Map<String, dynamic>;
    store = _Session(fixture['store']['id'] as String);
    buyer = _Session(fixture['buyer']['id'] as String);
    dual = _Session(fixture['dual']['id'] as String);
    for (final pair in [(store, 'store'), (buyer, 'buyer'), (dual, 'dual')]) {
      await pair.$1.login(
          fixture[pair.$2]['email'] as String, fixture['password'] as String);
    }
    buyer.gate.acceptContext(userId: buyer.id, role: 'CONSUMER');
  });
  tearDownAll(() {
    if (!enabled) return;
    store.close();
    buyer.close();
    dual.close();
  });
  group('phase 7: real Flutter transport against isolated API', () {
    test(
        'photos → quote → request edit → requote → protected purchase → seller metrics',
        () async {
      final sellers = StoreSellersRemoteDataSource(store.client);
      final ana = await sellers.save('Ana QA');
      await sellers.save('Beto sin ventas QA');
      await expectLater(sellers.save('ana qa'), throwsA(status(409)));
      final offerId = fixture['offerId'] as String;
      final requestId = fixture['requestId'] as String;
      final conversationId = fixture['conversationId'] as String;
      await sellers.assign(offerId, ana.id);
      final chat = ChatRemoteDataSource(store.client, () => store.id);
      final consumerChat = ChatRemoteDataSource(buyer.client, () => buyer.id);
      final search = SearchRemoteDatasourceImpl(buyer.client);
      final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=');
      final imageDir =
          await Directory.systemTemp.createTemp('guia-phase7-image-');
      addTearDown(() => imageDir.delete(recursive: true));
      final image = await File('${imageDir.path}/qa.png').writeAsBytes(png);
      final requestPhotos = <String>[];
      final offerPhotos = <String>[];
      for (var i = 0; i < 5; i++) {
        requestPhotos.add(await buyer.client.uploadRequestImage(image.path));
        offerPhotos.add(await store.client.uploadOfferImage(image.path));
      }
      await search.updateSearchRequest(
          requestId: requestId,
          details: 'Detalle original QA',
          photoUrls: requestPhotos);
      await chat.quoteOffer(
          offerId: offerId,
          unitPrice: 20,
          updateDeliveryCost: true,
          deliveryCost: 3,
          sparePhotoUrls: offerPhotos);
      var detail = await chat.getRequestDetail(requestId, UserRole.store);
      expect(detail.photoUrls, requestPhotos);
      expect(detail.seller?.id, ana.id);
      expect(detail.requestChangedSinceQuote, isFalse);
      expect(
          (await consumerChat.getConversationDetails(conversationId))
              .sparePhotoUrls,
          offerPhotos);
      await search.updateSearchRequest(
          requestId: requestId,
          details: 'Detalle actualizado QA',
          photoUrls: requestPhotos.reversed.toList());
      detail = await chat.getRequestDetail(requestId, UserRole.store);
      expect(detail.requestChangedSinceQuote, isTrue);
      expect(detail.quotedRequest?.details, 'Detalle original QA');
      await chat.quoteOffer(
          offerId: offerId, brand: 'Marca QA', updateDeliveryCost: false);
      expect(
          (await chat.getRequestDetail(requestId, UserRole.store))
              .requestChangedSinceQuote,
          isTrue);
      await chat.quoteOffer(
          offerId: offerId, unitPrice: 20, updateDeliveryCost: false);
      expect(
          (await chat.getRequestDetail(requestId, UserRole.store))
              .requestChangedSinceQuote,
          isFalse);
      await chat.quoteOffer(
          offerId: offerId, unitPrice: 25, updateDeliveryCost: false);
      await expectLater(consumerChat.buyOffer(offerId, expectedTotal: 43),
          throwsA(status(409)));
      await consumerChat.buyOffer(offerId, expectedTotal: 53);
      await expectLater(sellers.assign(offerId, null), throwsA(status(409)));
      await expectLater(
          chat.quoteOffer(
              offerId: offerId, unitPrice: 90, updateDeliveryCost: false),
          throwsA(status(409)));
      expect(
          (await chat.getRequestDetail(requestId, UserRole.store))
              .canChangeSeller,
          isFalse);
      await chat.deliverOffer(offerId);
      await sellers.remove(ana.id);
      final consumerView = await buyer.client.get('search/$requestId/offers');
      expect(jsonEncode(consumerView.data).toLowerCase(),
          isNot(contains('seller')));
      final metric = await ReportsRemoteDataSourceImpl(store.client)
          .getStoreMetric('M-T14');
      expect(metric.unit, 'currency_usd');
      final rows = metric.sellerSales!.rows;
      final removed = rows.singleWhere((row) => row.sellerId == ana.id);
      expect(removed.seller, 'Ana QA (eliminado)');
      expect(removed.sales, 1);
      expect(removed.amount, 50); // two units × 25, delivery excluded
      expect(removed.share, 62.5);
      expect(rows.singleWhere((row) => row.sellerId == null).amount, 30);
      expect(
          rows.singleWhere((row) => row.seller == 'Beto sin ventas QA').sales,
          0);
    });
    test(
        'second profile keeps the active role and refresh token; workshop cannot use seller routes',
        () async {
      final profiles =
          ProfilesRemoteDataSource(store.client, store.credentials);
      final added = await profiles.addWorkshop(description: 'Taller QA');
      expect(added.active, UserRole.store);
      expect(added.hasBoth, isTrue);
      expect(added.workshopVerified, isFalse);
      final previousRefresh = store.refresh;
      expect(store.gate.beginTransition(), isTrue);
      final workshop =
          await profiles.switchProfile(UserRole.workshop, store.id);
      expect(workshop.role, UserRole.workshop);
      expect(store.refresh, previousRefresh);
      store.gate.acceptContext(userId: store.id, role: 'WORKSHOP');
      await expectLater(StoreSellersRemoteDataSource(store.client).list(),
          throwsA(status(403)));
      expect(store.gate.beginTransition(), isTrue);
      final restored = await profiles.switchProfile(UserRole.store, store.id);
      store.gate.acceptContext(userId: store.id, role: 'STORE');
      expect(restored.role, UserRole.store);
      expect(store.refresh, previousRefresh);
      expect(
          await StoreSellersRemoteDataSource(store.client).list(), isNotEmpty);
    });
    test(
        'purchase and contacted-workshop reviews remain separated on the same account',
        () async {
      final reviews = ReviewsRemoteDataSource(buyer.client);
      final target = dual.id;
      await reviews.createReview(
          offerId: fixture['dualOfferId'] as String,
          rating: 4,
          comentario: 'Compra QA');
      await reviews.trackProviderContact(
          fixture['dual']['workshopId'] as String, 'PHONE');
      // Contact tracking returns 202; wait for authoritative persistence,
      // then create the review once. This helper is QA-only and read-only.
      final persisted = await Process.run('node', [
        '${Directory.current.path}/tool/phase7/seed_api_fixture.cjs',
        '--wait-contact',
        buyer.id,
        target,
      ]);
      expect(persisted.exitCode, 0, reason: '${persisted.stderr}');
      await reviews.createReview(
          targetId: target, rating: 5, comentario: 'Taller QA');
      final storeReviews = await reviews.getReviewsByTarget(target,
          profile: ReviewTargetProfile.store);
      final workshopReviews = await reviews.getReviewsByTarget(target,
          profile: ReviewTargetProfile.mechanic);
      expect(storeReviews.items.map((r) => r.rating), [4]);
      expect(workshopReviews.items.map((r) => r.rating), [5]);
      expect(
          (await reviews.getMyReview(target,
                  profile: ReviewTargetProfile.store))
              .review
              ?.rating,
          4);
      expect(
          (await reviews.getMyReview(target,
                  profile: ReviewTargetProfile.mechanic))
              .review
              ?.rating,
          5);
    });
  },
      skip: enabled
          ? false
          : 'Requires the isolated phase-7 API and disposable fixture; see docs/pruebas-fase-7.md');
}

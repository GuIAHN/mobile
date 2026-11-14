import 'dart:async';
import 'package:guiautomotriz_mobile/shared/provider_feedback/provider_feedback_scope.dart';
import 'package:flutter/material.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/reviews/domain/entities/review.dart';
import 'package:guiautomotriz_mobile/features/reviews/domain/repositories/reviews_repository.dart';
import 'package:guiautomotriz_mobile/features/reviews/presentation/pages/provider_reviews_page.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart' as qa;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/router/route_names.dart';
import 'package:guiautomotriz_mobile/features/reviews/data/datasources/reviews_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/reviews/data/repositories/reviews_repository_impl.dart';
import 'package:guiautomotriz_mobile/features/reviews/presentation/providers/reviews_providers.dart';

class _Client extends Mock implements DioClient {}

void main() {
  setUpAll(qa.loadQaFonts);
  for (final profile in ReviewTargetProfile.values) {
    for (final width in [320.0, 430.0]) {
      for (final stage in ['loading', 'error', 'empty', 'data']) {
        testWidgets('received reviews $profile $stage at $width with 2x text',
            (tester) async {
          tester.view.physicalSize = Size(width, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final pending = Completer<PaginatedReviews>();
          final key = GlobalKey();
          await tester.pumpWidget(ProviderScope(
              overrides: [
                reviewsProvider.overrideWith((ref, target) {
                  expect(target, ReviewTarget('dual', profile));
                  if (stage == 'loading') return pending.future;
                  if (stage == 'error') throw Exception('Sin conexión');
                  return Future.value(
                      PaginatedReviews(total: stage == 'empty' ? 0 : 1, items: [
                    if (stage == 'data')
                      Review(
                          id: 'review',
                          authorId: 'buyer',
                          targetId: 'dual',
                          rating: 5,
                          comentario: 'Buen servicio',
                          createdAt: DateTime.utc(2026, 11, 13),
                          authorName: 'Cliente'),
                  ]));
                }),
              ],
              child: RepaintBoundary(
                  key: key,
                  child: MaterialApp(
                    theme: AppTheme.light(),
                    debugShowCheckedModeBanner: false,
                    builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                            textScaler: const TextScaler.linear(2),
                            disableAnimations: true,
                            padding:
                                const EdgeInsets.only(top: 44, bottom: 34)),
                        child: child!),
                    home: ProviderReviewsPage(
                        targetId: 'dual',
                        targetProfile: profile,
                        isOwnProfile: true),
                  ))));
          if (stage == 'loading') {
            await tester.pump();
          } else {
            await tester.pumpAndSettle();
          }
          expect(
              find.text(profile == ReviewTargetProfile.store
                  ? 'Tienda'
                  : 'Taller / mecánico'),
              findsOneWidget);
          expect(tester.takeException(), isNull);
          await qa.capture(
              tester, key, 'phase4-reviews-${profile.name}-$stage-$width');
        });
      }
    }
  }

  test('workshop reputation uses MECHANIC and never WORKSHOP', () {
    expect(ReviewTargetProfile.mechanic.value, 'MECHANIC');
    expect(ReviewTargetProfile.parse('WORKSHOP'), isNull);
    expect(const ReviewTarget('same', ReviewTargetProfile.store),
        isNot(const ReviewTarget('same', ReviewTargetProfile.mechanic)));
  });

  for (final profile in ReviewTargetProfile.values) {
    test('routes retain $profile for public, received and editor contexts', () {
      for (final path in [
        RouteNames.providerReviewsPath('dual', profile: profile),
        RouteNames.receivedReviewsPath('dual', profile: profile),
        RouteNames.reviewEditorPath(
            targetId: 'dual', providerName: 'Negocio', profile: profile),
      ]) {
        expect(Uri.parse(path).queryParameters['profile'], profile.value);
      }
    });
  }

  test('purchase editor infers STORE without changing purchase identity', () {
    final query = Uri.parse(RouteNames.reviewEditorPath(
            targetId: 'dual', offerId: 'offer', providerName: 'Tienda'))
        .queryParameters;
    expect(query['profile'], 'STORE');
    expect(query['offerId'], 'offer');
    expect(
        const ProviderFeedbackTarget(
                userId: 'dual',
                profileId: 's',
                name: 'Tienda',
                offerId: 'offer')
            .targetProfile,
        ReviewTargetProfile.store);
  });

  test('same account has isolated public lists, personal status and pagination',
      () async {
    final client = _Client();
    final requests = <({String path, Map<String, dynamic> query})>[];
    when(() =>
            client.get(any(), queryParameters: any(named: 'queryParameters')))
        .thenAnswer((invocation) async {
      final path = invocation.positionalArguments.single as String;
      final query = Map<String, dynamic>.from(
          invocation.namedArguments[#queryParameters] as Map);
      requests.add((path: path, query: query));
      final profile = query['profile'] as String;
      final page = query['page'] as int? ?? 1;
      final review = {
        'id': '$profile-$page',
        'targetId': 'dual',
        'rating': profile == 'STORE' ? 5 : 2,
        'createdAt': '2026-11-13T10:00:00Z',
      };
      return Response(
          requestOptions: RequestOptions(path: path),
          data: path.startsWith('/users/')
              ? {
                  'items': [review],
                  'page': page,
                  'limit': 1,
                  'total': 2
                }
              : {
                  'hasReviewed': profile == 'STORE',
                  'review': profile == 'STORE' ? review : null
                });
    });
    final container = ProviderContainer(overrides: [
      reviewsRepositoryProvider.overrideWithValue(
          ReviewsRepositoryImpl(ReviewsRemoteDataSource(client))),
    ]);
    addTearDown(container.dispose);
    const store = ReviewTarget('dual', ReviewTargetProfile.store);
    const workshop = ReviewTarget('dual', ReviewTargetProfile.mechanic);
    final storeSubscription =
        container.listen(paginatedReviewsProvider(store), (_, __) {});
    final workshopSubscription =
        container.listen(paginatedReviewsProvider(workshop), (_, __) {});
    addTearDown(storeSubscription.close);
    addTearDown(workshopSubscription.close);
    expect(
        (await container.read(paginatedReviewsProvider(store).future))
            .items
            .single
            .id,
        'STORE-1');
    expect(
        (await container.read(paginatedReviewsProvider(workshop).future))
            .items
            .single
            .id,
        'MECHANIC-1');
    await container.read(paginatedReviewsProvider(store).notifier).loadMore();
    expect(
        container
            .read(paginatedReviewsProvider(store))
            .value!
            .items
            .map((r) => r.id),
        ['STORE-1', 'STORE-2']);
    expect(
        container
            .read(paginatedReviewsProvider(workshop))
            .value!
            .items
            .single
            .id,
        'MECHANIC-1');
    final shopStatus = await container.read(myReviewProvider((
      targetId: 'dual',
      offerId: null,
      profile: ReviewTargetProfile.store
    )).future);
    final workshopStatus = await container.read(myReviewProvider((
      targetId: 'dual',
      offerId: null,
      profile: ReviewTargetProfile.mechanic
    )).future);
    expect(shopStatus.hasReviewed, isTrue);
    expect(workshopStatus.hasReviewed, isFalse);
    expect(
        requests.every(
            (r) => const ['STORE', 'MECHANIC'].contains(r.query['profile'])),
        isTrue);
    expect(requests.where((r) => r.query['page'] == 2).single.query['profile'],
        'STORE');
  });

  test('a late store response cannot mark the workshop reviewed', () async {
    final client = _Client();
    final storeResponse = Completer<Response<dynamic>>();
    final workshopResponse = Completer<Response<dynamic>>();
    when(() => client.get('/reviews/mine/dual',
            queryParameters: any(named: 'queryParameters')))
        .thenAnswer((call) =>
            (call.namedArguments[#queryParameters] as Map)['profile'] == 'STORE'
                ? storeResponse.future
                : workshopResponse.future);
    final container = ProviderContainer(overrides: [
      reviewsRepositoryProvider.overrideWithValue(
          ReviewsRepositoryImpl(ReviewsRemoteDataSource(client))),
    ]);
    addTearDown(container.dispose);
    final store = myReviewProvider(
        (targetId: 'dual', offerId: null, profile: ReviewTargetProfile.store));
    final workshop = myReviewProvider((
      targetId: 'dual',
      offerId: null,
      profile: ReviewTargetProfile.mechanic
    ));
    final s = container.listen(store, (_, __) {}),
        w = container.listen(workshop, (_, __) {});
    addTearDown(s.close);
    addTearDown(w.close);
    workshopResponse.complete(Response(
        requestOptions: RequestOptions(path: ''),
        data: {'hasReviewed': false, 'review': null}));
    expect((await container.read(workshop.future)).hasReviewed, isFalse);
    expect(container.read(store).isLoading, isTrue);
    storeResponse
        .complete(Response(requestOptions: RequestOptions(path: ''), data: {
      'hasReviewed': true,
      'review': {
        'id': 'store-review',
        'rating': 5,
        'createdAt': '2026-11-13T10:00:00Z'
      }
    }));
    expect((await container.read(store.future)).hasReviewed, isTrue);
    expect(container.read(workshop).value!.hasReviewed, isFalse);
  });

  test('missing contact stays blocked and gives an actionable message',
      () async {
    final client = _Client();
    final options = RequestOptions(path: '/reviews');
    when(() => client.post('/reviews', data: any(named: 'data')))
        .thenThrow(DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(requestOptions: options, statusCode: 422, data: {
        'message': 'You must have contacted this provider before reviewing them'
      }),
    ));
    final result = await ReviewsRepositoryImpl(ReviewsRemoteDataSource(client))
        .createReview(targetId: 'workshop-account', rating: 5);
    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure.message, contains('Llamar o WhatsApp'));
      expect(failure.message, contains('Antes de publicar'));
    }, (_) => fail('Missing contact must not publish a review'));
    verify(() => client.post('/reviews',
        data: {'targetId': 'workshop-account', 'rating': 5})).called(1);
  });

  test(
      'self-review refusal stays a failure; target profile is not added to POST',
      () async {
    final client = _Client();
    final options = RequestOptions(path: '/reviews');
    when(() => client.post('/reviews', data: any(named: 'data')))
        .thenThrow(DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(
          requestOptions: options,
          statusCode: 422,
          data: {'message': 'You cannot review yourself'}),
    ));
    final result = await ReviewsRepositoryImpl(ReviewsRemoteDataSource(client))
        .createReview(targetId: 'dual', rating: 5);
    expect(result.isLeft(), isTrue);
    verify(() =>
            client.post('/reviews', data: {'targetId': 'dual', 'rating': 5}))
        .called(1);
  });
}

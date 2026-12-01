import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import '../../../home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/reviews/domain/entities/my_review_status.dart';
import 'package:guiautomotriz_mobile/features/reviews/domain/entities/review.dart';
import 'package:guiautomotriz_mobile/features/reviews/presentation/providers/reviews_providers.dart';
import 'package:guiautomotriz_mobile/features/reviews/presentation/widgets/provider_review_action_card.dart';

void main() {
  setUpAll(qa.loadQaFonts);
  for (final width in [320.0, 430.0]) {
    testWidgets('service review entry and form fit $width with 2x text',
        (tester) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(ProviderScope(
          overrides: [
            myReviewProvider.overrideWith(
                (ref, key) async => const MyReviewStatus(hasReviewed: false)),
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
                        padding: const EdgeInsets.only(top: 44, bottom: 34)),
                    child: child!),
                home: const Scaffold(
                    body: SafeArea(
                        child: SingleChildScrollView(
                            padding: EdgeInsets.all(24),
                            child: ProviderReviewActionCard(
                                targetId: 'workshop-account',
                                providerProfileId: 'workshop-profile',
                                providerName: 'Multirepuestos El Pana')))),
              ))));
      await tester.pumpAndSettle();
      final action = find.widgetWithText(OutlinedButton, 'DEJAR VALORACIÓN');
      await tester.ensureVisible(action);
      expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      final actionBounds = tester.getRect(action);
      final labelBounds = tester.getRect(find.text('DEJAR VALORACIÓN'));
      expect(labelBounds.top, greaterThanOrEqualTo(actionBounds.top));
      expect(labelBounds.bottom, lessThanOrEqualTo(actionBounds.bottom));
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'service-review-entry-$width');
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Valoración del servicio mecánico'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'service-review-form-$width');
      final publish = find.widgetWithText(ElevatedButton, 'PUBLICAR RESEÑA');
      await tester.ensureVisible(publish);
      await tester.pumpAndSettle();
      final publishBounds = tester.getRect(publish);
      final publishLabel = tester.getRect(find.text('PUBLICAR RESEÑA'));
      expect(publishLabel.top, greaterThanOrEqualTo(publishBounds.top));
      expect(publishLabel.bottom, lessThanOrEqualTo(publishBounds.bottom));
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'service-review-form-actions-$width');
    });
  }

  testWidgets(
      'service review entry remains visible without local contact history',
      (tester) async {
    var localReads = 0;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          myReviewProvider.overrideWith((ref, key) async {
            expect(key.profile, ReviewTargetProfile.mechanic);
            expect(key.offerId, isNull);
            return const MyReviewStatus(hasReviewed: false);
          }),
          hasContactedProviderProvider.overrideWith((ref, id) async {
            localReads++;
            throw Exception('Local storage unavailable');
          }),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: ProviderReviewActionCard(
          targetId: 'workshop-account',
          providerProfileId: 'workshop-profile',
          providerName: 'Multirepuestos El Pana',
        ))))));
    await tester.pumpAndSettle();
    expect(find.text('DEJAR VALORACIÓN'), findsOneWidget);
    expect(find.textContaining('Llamar o WhatsApp'), findsOneWidget);
    expect(localReads, 0);
    await tester.tap(find.text('DEJAR VALORACIÓN'));
    await tester.pumpAndSettle();
    expect(find.text('Valoración del servicio mecánico'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('purchase context exposes the store review action',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myReviewProvider.overrideWith(
            (ref, targetId) async => const MyReviewStatus(hasReviewed: false),
          ),
          hasContactedProviderProvider.overrideWith(
            (ref, providerProfileId) async => false,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ProviderReviewActionCard(
              targetId: 'store-user-1',
              providerProfileId: 'store-1',
              providerName: 'Repuestos Centro',
              offerId: 'offer-cancelled',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DEJAR VALORACIÓN'), findsOneWidget);
    expect(find.text('Valora tu experiencia'), findsOneWidget);
    await tester.tap(find.text('DEJAR VALORACIÓN'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cómo fue tu experiencia?'), findsOneWidget);
    expect(find.text('Valoración de la tienda'), findsOneWidget);
    expect(
        find.text(
            'Califica a Repuestos Centro. Las estrellas son obligatorias.'),
        findsOneWidget);
  });

  testWidgets('centers the existing provider rating stars', (tester) async {
    final review = Review(
      id: 'review-1',
      authorId: 'consumer-1',
      targetId: 'mechanic-user-1',
      rating: 4,
      createdAt: DateTime(2026),
      authorName: 'Cliente',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myReviewProvider.overrideWith(
            (ref, targetId) async => MyReviewStatus(
              hasReviewed: true,
              review: review,
            ),
          ),
          hasContactedProviderProvider.overrideWith(
            (ref, providerProfileId) async => true,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ProviderReviewActionCard(
              targetId: 'mechanic-user-1',
              providerProfileId: 'mechanic-profile-1',
              providerName: 'Mecánico Centro',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final stars = find.byKey(const Key('provider-own-review-stars'));
    expect(stars, findsOneWidget);
    expect(tester.getCenter(stars).dx, closeTo(400, 0.1));
  });
}

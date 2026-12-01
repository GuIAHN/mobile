import '../../../../core/di/ads_dependencies.dart';
export '../../../../core/di/ads_dependencies.dart';
import '../../../../core/session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/enums/service_type.dart';
import '../../../../core/providers/cache_for.dart';
import '../../../../core/domain/entities/promo.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/session/session_generation_provider.dart';
import '../../domain/entities/ad.dart';

// --- Data Layer ---

// --- Domain Layer ---

// --- Presentation Layer ---

final adsFeedProvider = FutureProvider.autoDispose<List<Ad>>((ref) async {
  ref.cacheFor(const Duration(minutes: 5));
  final position = ref.watch(userLocationProvider).valueOrNull;

  final usecase = ref.watch(getAdsUseCaseProvider);
  final result = await usecase.call(position?.latitude, position?.longitude);

  return result.fold(
    (failure) => throw Exception(failure.message),
    (ads) => ads,
  );
}, dependencies: [
  profileGenerationProvider,
  getAdsUseCaseProvider,
  userLocationProvider
]);

/// Adaptador que toma exclusivamente los Ads del backend y los convierte en
/// Promos para la UI.
final adsAsPromosProvider = FutureProvider.family
    .autoDispose<List<Promo>, ServiceType>((ref, type) async {
  final ads = await ref.watch(adsFeedProvider.future);
  return ads.map((ad) {
    return Promo(
      id: ad.id,
      title: ad.title,
      subtitle: ad.description ?? ad.brandName,
      iconName: 'local_offer_outlined',
      gradientColors: const [0xFFF25C05, 0xFFF25C05],
      imageUrl: ad.mediaUrl,
      ctaUrl: ad.ctaUrl,
    );
  }).toList();
}, dependencies: [profileGenerationProvider, adsFeedProvider]);

// --- Tracking State ---

class AdTrackerNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionGenerationProvider);
    return {};
  }

  void trackImpression(String? adId) {
    if (adId == null || state.contains(adId)) return;

    // Add to tracked set immediately to prevent duplicates
    state = {...state, adId};

    // Fire and forget
    _executeImpression(adId);
  }

  Future<void> _executeImpression(String adId) async {
    try {
      final positionAsync = ref.read(userLocationProvider);
      final position = positionAsync.value;

      final usecase = ref.read(trackAdImpressionUseCaseProvider);
      await usecase.call(
          adId, position?.latitude ?? 0.0, position?.longitude ?? 0.0);
    } catch (e) {
      // Ignorar errores silenciosamente para no afectar la UI
    }
  }

  // Conjunto local privado para deduplicar clics en la misma sesión
  // (No lo exponemos en el state porque la UI no necesita redibujarse cuando se hace clic)
  final Set<String> _trackedClicks = {};

  void trackClick(String? adId) {
    if (adId == null || _trackedClicks.contains(adId)) return;

    // Add to local set to prevent duplicate clicks per session
    _trackedClicks.add(adId);

    // Fire and forget
    _executeClick(adId);
  }

  Future<void> _executeClick(String adId) async {
    try {
      final positionAsync = ref.read(userLocationProvider);
      final position = positionAsync.value;

      final usecase = ref.read(trackAdClickUseCaseProvider);
      await usecase.call(
          adId, position?.latitude ?? 0.0, position?.longitude ?? 0.0);
    } catch (e) {
      // Ignorar errores silenciosamente
    }
  }
}

final adTrackerProvider = NotifierProvider<AdTrackerNotifier, Set<String>>(
    AdTrackerNotifier.new,
    dependencies: [
      profileGenerationProvider,
      sessionGenerationProvider,
      userLocationProvider,
      trackAdImpressionUseCaseProvider,
      trackAdClickUseCaseProvider
    ]);

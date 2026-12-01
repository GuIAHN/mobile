import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/repositories/promo_tracking.dart';
import '../../features/ads/presentation/providers/ads_provider.dart';

final promoTrackingProvider = Provider<PromoTracking>((ref) => PromoTracking(
      trackImpression: (id) =>
          ref.read(adTrackerProvider.notifier).trackImpression(id),
      trackClick: (id) => ref.read(adTrackerProvider.notifier).trackClick(id),
    ));

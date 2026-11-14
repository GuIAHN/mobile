/// Advertising commands exposed to reusable promotional UI.
class PromoTracking {
  const PromoTracking(
      {required this.trackImpression, required this.trackClick});
  final void Function(String? id) trackImpression;
  final void Function(String? id) trackClick;
}

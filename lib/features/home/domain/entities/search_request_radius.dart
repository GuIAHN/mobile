/// Publication limits for POST /search; the provider directory has its own range.
abstract final class SearchRequestRadius {
  static const minKm = 5;
  static const maxKm = 2000;
  static const defaultKm = maxKm;

  static int? parse(String text) {
    if (!RegExp(r'^\d{1,4}$').hasMatch(text)) return null;
    final value = int.tryParse(text);
    return value != null && value >= minKm && value <= maxKm ? value : null;
  }
}

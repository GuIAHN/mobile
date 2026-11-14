/// The plural field is authoritative, including an explicit empty gallery.
List<String> offerPhotoUrls(Map<String, dynamic> json) {
  final raw = json['sparePhotoUrls'];
  if (raw is List) {
    return List.unmodifiable(raw
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet());
  }
  final cover = json['sparePhotoUrl']?.toString().trim();
  return cover == null || cover.isEmpty ? const [] : List.unmodifiable([cover]);
}

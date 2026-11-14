import '../../domain/entities/quoted_request.dart';

class QuotedRequestModel extends QuotedRequest {
  const QuotedRequestModel({super.details, super.photoUrls});

  static QuotedRequestModel? fromJson(Object? value) {
    if (value is! Map) return null;
    return QuotedRequestModel(
        details: value['details']?.toString(),
        photoUrls: List.unmodifiable(
            (value['photoUrls'] is List ? value['photoUrls'] as List : const [])
                .whereType<String>()
                .where((url) => url.trim().isNotEmpty)));
  }
}

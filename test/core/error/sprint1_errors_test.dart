import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/error/error_mapper.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';

void main() {
  test(
      'maps edit conflicts and unavailable photos from standard error envelopes',
      () {
    Failure failure(int status, Map<String, dynamic> body) {
      final request = RequestOptions(path: '/search/r');
      return ErrorMapper.map(DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response(
              requestOptions: request, statusCode: status, data: body)));
    }

    for (final nested in [false, true]) {
      final price = {'reason': 'OFFER_PRICE_CHANGED', 'totalCost': '39.05'};
      final mapped = failure(409, nested ? {'data': price} : price);
      expect(mapped, const OfferPriceChangedFailure(totalCost: 39.05));
      final limit = {'reason': 'UPLOAD_RATE_LIMITED'};
      expect(failure(429, nested ? {'data': limit} : limit),
          isA<UploadRateLimitedFailure>());
      final history = {'reason': 'PHOTO_HISTORY_FULL'};
      expect(failure(422, nested ? {'data': history} : history),
          isA<RequestPhotoHistoryFullFailure>());
    }
    expect(
        failure(409, {
          'data': {'reason': 'OFFER_PRICE_CHANGED', 'totalCost': 'NaN'}
        }),
        const OfferPriceChangedFailure());
    expect(failure(409, {'reason': 'SEARCH_REQUEST_NOT_EDITABLE'}),
        isA<RequestNotEditableFailure>());
    expect(
        failure(422, {
          'data': {'reason': 'PHOTOS_NOT_AVAILABLE'}
        }),
        isA<RequestPhotosUnavailableFailure>());
  });
}

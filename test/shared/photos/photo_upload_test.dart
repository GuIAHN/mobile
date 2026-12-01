import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/network/profile_dio_client_provider.dart';
import 'package:guiautomotriz_mobile/shared/photos/data/photo_upload_remote_datasource.dart';
import 'package:guiautomotriz_mobile/shared/photos/data/photo_upload_repository_impl.dart';
import 'package:guiautomotriz_mobile/shared/photos/domain/photo_upload_repository.dart';
import 'package:guiautomotriz_mobile/shared/photos/presentation/photo_upload_providers.dart';
import 'package:guiautomotriz_mobile/shared/photos/request_photos_controller.dart';
import 'request_photos_controller_test.dart' show jpeg;

class _Client extends Mock implements DioClient {}

void main() {
  for (final purpose in PhotoPurpose.values) {
    test('uploads ${purpose.name} through its matching endpoint only',
        () async {
      final client = _Client();
      when(() => client.uploadOfferImage('image'))
          .thenAnswer((_) async => 'offer-url');
      when(() => client.uploadRequestImage('image'))
          .thenAnswer((_) async => 'request-url');
      final repository =
          PhotoUploadRepositoryImpl(PhotoUploadRemoteDataSource(client));
      expect(await repository.upload('image', purpose),
          Right<Failure, String>('${purpose.name}-url'));
      if (purpose == PhotoPurpose.offer) {
        verify(() => client.uploadOfferImage('image')).called(1);
        verifyNever(() => client.uploadRequestImage(any()));
      } else {
        verify(() => client.uploadRequestImage('image')).called(1);
        verifyNever(() => client.uploadOfferImage(any()));
      }
    });
  }
  test('quota failure survives mapping and reaches the photo draft', () async {
    final client = _Client();
    final request = RequestOptions(path: '/upload/offers');
    when(() => client.uploadOfferImage(any())).thenThrow(DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: request, statusCode: 429, data: {
          'data': {'reason': 'UPLOAD_RATE_LIMITED'}
        })));
    final container = ProviderContainer(
        overrides: [profileDioClientProvider.overrideWithValue(client)]);
    addTearDown(container.dispose);
    final controller =
        RequestPhotosController(container.read(offerPhotoUploadProvider));
    addTearDown(controller.dispose);
    await controller.add(jpeg('image.jpg'));
    expect(controller.ready, isFalse);
    expect(controller.photos.single.error, contains('60 fotos por hora'));
    verify(() => client.uploadOfferImage(any())).called(1);
  });
}

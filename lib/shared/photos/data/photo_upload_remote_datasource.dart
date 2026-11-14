import '../../../core/network/dio_client.dart';
import '../domain/photo_upload_repository.dart';

class PhotoUploadRemoteDataSource {
  PhotoUploadRemoteDataSource(this.client);
  final DioClient client;

  Future<String> upload(String path, PhotoPurpose purpose) =>
      purpose == PhotoPurpose.offer
          ? client.uploadOfferImage(path)
          : client.uploadRequestImage(path);
}

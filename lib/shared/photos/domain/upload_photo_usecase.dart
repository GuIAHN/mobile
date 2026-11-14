import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import 'photo_upload_repository.dart';

class UploadPhotoUseCase {
  UploadPhotoUseCase(this.repository, this.purpose);
  final PhotoUploadRepository repository;
  final PhotoPurpose purpose;

  Future<Either<Failure, String>> call(String path) =>
      repository.upload(path, purpose);
}

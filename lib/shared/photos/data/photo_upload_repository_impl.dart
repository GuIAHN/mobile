import 'package:dartz/dartz.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failures.dart';
import '../domain/photo_upload_repository.dart';
import 'photo_upload_remote_datasource.dart';

class PhotoUploadRepositoryImpl implements PhotoUploadRepository {
  PhotoUploadRepositoryImpl(this.remoteDataSource);
  final PhotoUploadRemoteDataSource remoteDataSource;

  @override
  Future<Either<Failure, String>> upload(
      String path, PhotoPurpose purpose) async {
    try {
      return Right(await remoteDataSource.upload(path, purpose));
    } catch (error) {
      return Left(ErrorMapper.map(error));
    }
  }
}

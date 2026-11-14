import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';

enum PhotoPurpose { request, offer }

abstract class PhotoUploadRepository {
  Future<Either<Failure, String>> upload(String path, PhotoPurpose purpose);
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../../shared/photos/data/photo_upload_remote_datasource.dart';
import '../../shared/photos/data/photo_upload_repository_impl.dart';
import '../../shared/photos/domain/photo_upload_repository.dart';
import '../../shared/photos/domain/upload_photo_usecase.dart';

final photoUploadRepositoryProvider = Provider<PhotoUploadRepository>(
    (ref) => PhotoUploadRepositoryImpl(
        PhotoUploadRemoteDataSource(ref.watch(profileDioClientProvider))),
    dependencies: [profileDioClientProvider]);

final uploadRequestPhotoUseCaseProvider = Provider<UploadPhotoUseCase>(
    (ref) => UploadPhotoUseCase(
        ref.watch(photoUploadRepositoryProvider), PhotoPurpose.request),
    dependencies: [photoUploadRepositoryProvider]);

final uploadOfferPhotoUseCaseProvider = Provider<UploadPhotoUseCase>(
    (ref) => UploadPhotoUseCase(
        ref.watch(photoUploadRepositoryProvider), PhotoPurpose.offer),
    dependencies: [photoUploadRepositoryProvider]);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/photo_dependencies.dart';
import '../domain/upload_photo_usecase.dart';

/// Adapts domain failures to the draft controller's upload callback contract.
Future<String> _upload(UploadPhotoUseCase useCase, String path) async {
  final result = await useCase(path);
  return result.fold((failure) => throw failure, (url) => url);
}

final requestPhotoUploadProvider =
    Provider<Future<String> Function(String)>((ref) {
  final useCase = ref.watch(uploadRequestPhotoUseCaseProvider);
  return (path) => _upload(useCase, path);
}, dependencies: [uploadRequestPhotoUseCaseProvider]);

final offerPhotoUploadProvider =
    Provider<Future<String> Function(String)>((ref) {
  final useCase = ref.watch(uploadOfferPhotoUseCaseProvider);
  return (path) => _upload(useCase, path);
}, dependencies: [uploadOfferPhotoUseCaseProvider]);

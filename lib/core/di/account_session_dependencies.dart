import '../domain/usecases/account_memory_usecases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/repositories/account_storage.dart';
import '../domain/repositories/session_lifecycle.dart';
import '../storage/secure_storage.dart';
import '../network/token_refresh_coordinator.dart';

final accountStorageProvider =
    Provider<AccountStorage>((ref) => ref.watch(secureStorageProvider));
final sessionLifecycleProvider = Provider<SessionLifecycle>(
    (ref) => ref.watch(tokenRefreshCoordinatorProvider));

final reviewMemoryUseCaseProvider = Provider(
    (ref) => ReviewMemoryUseCase(ref.watch(accountStorageProvider)),
    dependencies: [accountStorageProvider]);
final onboardingMemoryUseCaseProvider = Provider(
    (ref) => OnboardingMemoryUseCase(ref.watch(accountStorageProvider)),
    dependencies: [accountStorageProvider]);

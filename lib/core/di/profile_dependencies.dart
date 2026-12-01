import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import '../network/token_refresh_coordinator.dart';
import '../../features/auth/data/datasources/profiles_remote_datasource.dart';
import '../../features/auth/data/repositories/profiles_repository_impl.dart';
import '../../features/auth/domain/repositories/profiles_repository.dart';
import '../../features/auth/domain/usecases/create_second_profile_usecase.dart';
import '../../features/auth/domain/usecases/get_account_profiles_usecase.dart';
import '../../features/auth/domain/usecases/switch_profile_usecase.dart';
import '../../features/auth/domain/usecases/synchronize_profile_usecase.dart';

// Infrastructure bindings live at the composition root, not in widgets.
final profilesRemoteDataSourceProvider = Provider<ProfilesRemoteDataSource>(
    (ref) => ProfilesRemoteDataSource(ref.watch(dioClientProvider),
        ref.watch(tokenRefreshCoordinatorProvider)));
final profilesRepositoryProvider = Provider<ProfilesRepository>((ref) =>
    ProfilesRepositoryImpl(ref.watch(profilesRemoteDataSourceProvider)));
final getAccountProfilesUseCaseProvider = Provider<GetAccountProfilesUseCase>(
    (ref) => GetAccountProfilesUseCase(ref.watch(profilesRepositoryProvider)));
final createSecondProfileUseCaseProvider = Provider<CreateSecondProfileUseCase>(
    (ref) => CreateSecondProfileUseCase(ref.watch(profilesRepositoryProvider)));
final switchProfileUseCaseProvider = Provider<SwitchProfileUseCase>(
    (ref) => SwitchProfileUseCase(ref.watch(profilesRepositoryProvider)));
final synchronizeProfileUseCaseProvider = Provider<SynchronizeProfileUseCase>(
    (ref) => SynchronizeProfileUseCase(ref.watch(profilesRepositoryProvider)));

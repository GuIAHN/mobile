import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/store_sellers/data/datasources/store_sellers_remote_datasource.dart';
import '../../features/store_sellers/data/datasources/seller_selection_local_datasource.dart';
import '../../features/store_sellers/data/repositories/store_sellers_repository_impl.dart';
import '../../features/store_sellers/domain/entities/seller_owner.dart';
import '../../features/store_sellers/domain/repositories/store_sellers_repository.dart';
import '../../features/store_sellers/domain/usecases/store_sellers_usecases.dart';
import '../providers/current_user_provider.dart';
import '../domain/enums/account_status.dart';
import '../error/failures.dart';
import '../network/profile_dio_client_provider.dart';
import '../session/profile_generation_provider.dart';
import '../storage/secure_storage.dart';
import 'profile_dependencies.dart';

final sellerOwnerProvider = FutureProvider<SellerOwner?>((ref) async {
  var alive = true;
  ref.onDispose(() => alive = false);
  final user = ref.watch(currentUserProvider);
  ref.watch(profileGenerationProvider);
  if (user == null ||
      !user.role.isStore ||
      !user.approved ||
      user.accountStatus != AccountStatus.active) {
    return null;
  }
  var storeId = user.profiles?.storeId;
  if (storeId == null) {
    final result = await ref.read(getAccountProfilesUseCaseProvider)();
    storeId = result.fold((f) => throw f, (profiles) => profiles.storeId);
  }
  if (!alive) throw const ForbiddenFailure();
  return storeId == null ? null : SellerOwner(user.id, storeId);
}, dependencies: [
  currentUserProvider,
  profileGenerationProvider,
  getAccountProfilesUseCaseProvider
]);

final storeSellersRepositoryProvider = Provider<StoreSellersRepository>(
    (ref) => StoreSellersRepositoryImpl(
        StoreSellersRemoteDataSource(ref.watch(profileDioClientProvider)),
        SellerSelectionLocalDataSource(ref.watch(secureStorageProvider))),
    dependencies: [profileDioClientProvider, secureStorageProvider]);
final getStoreSellersUseCaseProvider = Provider(
    (ref) => GetStoreSellersUseCase(ref.watch(storeSellersRepositoryProvider)),
    dependencies: [storeSellersRepositoryProvider]);
final saveStoreSellerUseCaseProvider = Provider(
    (ref) => SaveStoreSellerUseCase(ref.watch(storeSellersRepositoryProvider)),
    dependencies: [storeSellersRepositoryProvider]);
final removeStoreSellerUseCaseProvider = Provider(
    (ref) =>
        RemoveStoreSellerUseCase(ref.watch(storeSellersRepositoryProvider)),
    dependencies: [storeSellersRepositoryProvider]);
final assignOfferSellerUseCaseProvider = Provider(
    (ref) =>
        AssignOfferSellerUseCase(ref.watch(storeSellersRepositoryProvider)),
    dependencies: [storeSellersRepositoryProvider]);
final selectPhoneSellerUseCaseProvider = Provider((ref) {
  var alive = true;
  ref.onDispose(() => alive = false);
  final user = ref.watch(currentUserProvider);
  final generation = ref.watch(profileGenerationProvider);
  return SelectPhoneSellerUseCase(ref.watch(storeSellersRepositoryProvider),
      isCurrent: (owner) =>
          alive &&
          user?.id == owner.accountId &&
          user?.role.isStore == true &&
          user?.approved == true &&
          user?.accountStatus == AccountStatus.active &&
          ref.read(profileGenerationProvider) == generation);
}, dependencies: [
  storeSellersRepositoryProvider,
  currentUserProvider,
  profileGenerationProvider
]);
final selectedSellerUseCaseProvider = Provider(
    (ref) => SelectedSellerUseCase(ref.watch(storeSellersRepositoryProvider),
        () => ref.read(sellerOwnerProvider.future)),
    dependencies: [storeSellersRepositoryProvider, sellerOwnerProvider]);

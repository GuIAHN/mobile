import '../session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../session/session_generation_provider.dart';
import '../../features/purchases/data/datasources/purchases_remote_datasource.dart';
import '../../features/purchases/data/repositories/purchases_repository_impl.dart';
import '../../features/purchases/domain/repositories/purchases_repository.dart';
import '../../features/purchases/domain/usecases/get_consumer_purchases_usecase.dart';

final purchasesRemoteDataSourceProvider = Provider<PurchasesRemoteDataSource>(
    (ref) => PurchasesRemoteDataSource(ref.watch(profileDioClientProvider)),
    dependencies: [
      profileGenerationProvider,
      profileDioClientProvider,
      sessionGenerationProvider
    ]);

final purchasesRepositoryProvider = Provider<PurchasesRepository>(
    (ref) => PurchasesRepositoryImpl(
          ref.watch(purchasesRemoteDataSourceProvider),
        ),
    dependencies: [
      profileGenerationProvider,
      purchasesRemoteDataSourceProvider,
      sessionGenerationProvider
    ]);

final getConsumerPurchasesUseCaseProvider =
    Provider<GetConsumerPurchasesUseCase>(
        (ref) => GetConsumerPurchasesUseCase(
              ref.watch(purchasesRepositoryProvider),
            ),
        dependencies: [
      profileGenerationProvider,
      purchasesRepositoryProvider,
      sessionGenerationProvider
    ]);

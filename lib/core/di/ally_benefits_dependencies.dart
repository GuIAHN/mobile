import '../../features/reports/domain/usecases/get_current_ally_month_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/reports/data/repositories/ally_benefits_repository.dart';
import '../../features/reports/domain/entities/ally_benefits.dart';
import '../network/profile_dio_client_provider.dart';

final allyBenefitsRepositoryProvider = Provider<AllyBenefitsRepository>(
    (ref) => RemoteAllyBenefitsRepository(ref.watch(profileDioClientProvider)),
    dependencies: [profileDioClientProvider]);

final getCurrentAllyMonthUseCaseProvider = Provider(
  (ref) =>
      GetCurrentAllyMonthUseCase(ref.watch(allyBenefitsRepositoryProvider)),
  dependencies: [allyBenefitsRepositoryProvider],
);

final acceptAllyInvitationProvider = Provider(
  (ref) => ref.watch(allyBenefitsRepositoryProvider).acceptInvitation,
  dependencies: [allyBenefitsRepositoryProvider],
);

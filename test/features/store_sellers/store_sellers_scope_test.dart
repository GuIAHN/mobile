import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/di/store_sellers_dependencies.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/account_status.dart';
import 'package:guiautomotriz_mobile/core/providers/current_user_provider.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/user.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/account_profiles.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/entities/seller_owner.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/repositories/store_sellers_repository.dart';

class Repository extends Mock implements StoreSellersRepository {}

final input = StateProvider<User?>((ref) => null);
const dual = User(
    id: 'account',
    email: 'qa@example.test',
    name: 'Negocio',
    role: UserRole.store,
    profiles: AccountProfiles(storeId: 'store', workshopId: 'workshop'));
void main() {
  test(
      'same account switching to workshop disables the seller without erasing store preference',
      () async {
    final repo = Repository();
    when(() => repo.selected(const SellerOwner('account', 'store')))
        .thenAnswer((_) async => const Right('seller'));
    final container = ProviderContainer(overrides: [
      currentUserProvider.overrideWith((ref) => ref.watch(input)),
      storeSellersRepositoryProvider.overrideWithValue(repo)
    ]);
    addTearDown(container.dispose);
    container.read(input.notifier).state = dual;
    final selection = container.read(selectedSellerUseCaseProvider);
    expect((await selection.forNewOffer()).getOrElse(() => null)?.sellerId,
        'seller');
    container.read(input.notifier).state =
        dual.copyWith(role: UserRole.workshop);
    await container.pump();
    expect(
        (await container.read(selectedSellerUseCaseProvider).forNewOffer())
            .getOrElse(() => throw StateError('failed')),
        isNull);
    container.read(input.notifier).state = dual;
    await container.pump();
    expect(
        (await container.read(selectedSellerUseCaseProvider).forNewOffer())
            .getOrElse(() => null)
            ?.sellerId,
        'seller');
    verifyNever(
        () => repo.select(const SellerOwner('account', 'store'), any()));
  });
  for (final user in [
    null,
    dual.copyWith(role: UserRole.consumer),
    dual.copyWith(role: UserRole.workshop),
    dual.copyWith(approved: false),
    dual.copyWith(accountStatus: AccountStatus.inactive),
    dual.copyWith(accountStatus: AccountStatus.pendingDeletion)
  ]) {
    test(
        'seller owner rejects unauthorized context ${user?.role} ${user?.approved} ${user?.accountStatus}',
        () async {
      final container = ProviderContainer(
          overrides: [currentUserProvider.overrideWithValue(user)]);
      addTearDown(container.dispose);
      expect(await container.read(sellerOwnerProvider.future), isNull);
    });
  }
}

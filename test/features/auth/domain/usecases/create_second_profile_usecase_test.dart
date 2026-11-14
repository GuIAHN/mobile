import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/account_profiles.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/entities/second_profile_draft.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/entities/store_coverage_config.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/repositories/profiles_repository.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/usecases/create_second_profile_usecase.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/providers/profiles_providers.dart';

class _Repository extends Mock implements ProfilesRepository {}

const _store = AccountProfiles(active: UserRole.store, storeId: 's');
const _both =
    AccountProfiles(active: UserRole.store, storeId: 's', workshopId: 'w');

void main() {
  late _Repository repository;
  late CreateSecondProfileUseCase useCase;
  setUp(() {
    repository = _Repository();
    useCase = CreateSecondProfileUseCase(repository);
  });

  test('invalid draft never reaches the repository', () async {
    final result = await useCase(SecondProfileDraft(target: UserRole.store));
    expect(result.swap().getOrElse(() => throw StateError('expected failure')),
        isA<ValidationFailure>());
    verifyZeroInteractions(repository);
  });

  test('creation preserves server active profile and sends only workshop data',
      () async {
    when(repository.getProfiles).thenAnswer((_) async => const Right(_store));
    when(() => repository.addWorkshop(
        description: 'Motor',
        specialtyIds: ['motor'])).thenAnswer((_) async => const Right(_both));
    final result = await useCase(SecondProfileDraft(
        target: UserRole.workshop,
        description: ' Motor ',
        specialtyIds: ['motor']));
    expect(result, const Right<Failure, AccountProfiles>(_both));
    verifyInOrder([
      repository.getProfiles,
      () =>
          repository.addWorkshop(description: 'Motor', specialtyIds: ['motor'])
    ]);
    verifyNoMoreInteractions(repository);
  });

  test('retry after an ambiguous creation recovers without a duplicate POST',
      () async {
    when(repository.getProfiles).thenAnswer((_) async => const Right(_both));
    final result = await useCase(SecondProfileDraft(target: UserRole.workshop));
    expect(result, const Right<Failure, AccountProfiles>(_both));
    verify(repository.getProfiles).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('failed profile lookup does not attempt creation', () async {
    when(repository.getProfiles)
        .thenAnswer((_) async => const Left(NetworkFailure()));
    expect(await useCase(SecondProfileDraft(target: UserRole.workshop)),
        const Left<Failure, AccountProfiles>(NetworkFailure()));
    verify(repository.getProfiles).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('account without the counterpart cannot create a business profile',
      () async {
    when(repository.getProfiles)
        .thenAnswer((_) async => const Right(AccountProfiles()));
    expect(
        (await useCase(SecondProfileDraft(target: UserRole.workshop))).isLeft(),
        isTrue);
    verify(repository.getProfiles).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('draft freezes selections while asynchronous submission is pending', () {
    final brands = ['brand'], parts = ['part'];
    final draft = SecondProfileDraft(
        target: UserRole.store,
        address: 'Dirección',
        coverage: StoreCoverageConfig(
            servesAllBrands: false,
            brandIds: brands,
            sparePartsTypes: const ['ORIGINAL'],
            subcategoryIds: parts));
    brands.clear();
    parts.clear();
    expect(draft.validationFailure, isNull);
    expect(draft.coverage!.subcategoryIds, ['part']);
    expect(() => draft.coverage!.brandIds.clear(), throwsUnsupportedError);
  });

  test('late completion cannot update a logged-out or replaced account',
      () async {
    final pending = Completer<Either<Failure, AccountProfiles>>();
    when(repository.getProfiles).thenAnswer((_) => pending.future);
    var validSession = true, updated = false;
    final controller = ProfileCreationController(
        userId: 'u',
        useCase: useCase,
        canContinue: () => validSession,
        onCreated: (_) => updated = true);
    addTearDown(controller.dispose);
    final submitted =
        controller.submit(SecondProfileDraft(target: UserRole.workshop));
    validSession = false;
    pending.complete(const Right(_both));
    expect(await submitted, isFalse);
    expect(updated, isFalse);
    expect(controller.state.created, isNull);
  });
}

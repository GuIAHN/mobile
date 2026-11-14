import 'package:guiautomotriz_mobile/features/auth/domain/usecases/switch_profile_usecase.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/usecases/synchronize_profile_usecase.dart';
import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/features/auth/data/models/user_model.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/account_profiles.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/user.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/repositories/profiles_repository.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/usecases/register_usecase.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/usecases/upload_avatar_usecase.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/providers/auth_notifier.dart';
import 'package:guiautomotriz_mobile/core/session/auth_state.dart';

class MockProfiles extends Mock implements ProfilesRepository {}

class MockAuth extends Mock implements AuthRepository {}

class MockStorage extends Mock implements SecureStorage {}

const storeUser = User(
    id: 'u1',
    email: 'u@test.com',
    name: 'Cuenta compartida',
    role: UserRole.store,
    profiles: AccountProfiles(
        active: UserRole.store, storeId: 's1', workshopId: 'w1'));

class ProfileAuthHarness extends AuthNotifier {
  ProfileAuthHarness(
      {required ProfilesRepository profiles,
      required ProfileTransportGate gate,
      User user = storeUser})
      : super(
          loginUseCase: LoginUseCase(MockAuth()),
          registerUseCase: RegisterUseCase(MockAuth()),
          updateProfileUseCase: UpdateProfileUseCase(MockAuth()),
          uploadAvatarUseCase: UploadAvatarUseCase(MockAuth()),
          authRepository: MockAuth(),
          secureStorage: MockStorage(),
          switchProfileUseCase: SwitchProfileUseCase(profiles),
          synchronizeProfileUseCase: SynchronizeProfileUseCase(profiles),
          profileGate: gate,
        ) {
    state = AuthState(status: AuthStatus.authenticated, user: user);
    gate.acceptContext(userId: user.id, role: user.role.value);
  }
  @override
  Future<void> checkAuthStatus() async {}
  void replaceState(AuthState next) => state = next;
}

void main() {
  setUpAll(() => registerFallbackValue(UserRole.workshop));
  late MockProfiles repository;
  late ProfileTransportGate gate;
  late ProfileAuthHarness auth;
  final workshop = storeUser.copyWith(
      role: UserRole.workshop,
      profiles: const AccountProfiles(
          active: UserRole.workshop, storeId: 's1', workshopId: 'w1'));
  setUp(() {
    repository = MockProfiles();
    gate = ProfileTransportGate();
    auth = ProfileAuthHarness(profiles: repository, gate: gate);
  });
  tearDown(() {
    auth.dispose();
    gate.dispose();
  });
  test('availability, active role and verification remain separate', () {
    final user = UserModel.fromJson(const {
      'id': 'u1',
      'email': 'e@test.com',
      'userType': 'STORE',
      'approved': true,
      'profiles': {
        'active': 'STORE',
        'store': {'id': 's1'},
        'workshop': {'id': 'w1', 'verified': false}
      }
    });
    expect(user.profiles!.hasBoth, isTrue);
    expect(user.role, UserRole.store);
    expect(user.profiles!.workshopVerified, isFalse);
    expect(user.approved, isTrue);
    final mechanic = UserModel.fromJson(
        const {'id': 'u1', 'email': 'e@test.com', 'userType': 'MECHANIC'});
    expect(mechanic.profiles, isNull);
    expect(mechanic.role, UserRole.mechanic);
  });
  test(
      'switch hides data, retains identity and advances profile context on success',
      () async {
    final pending = Completer<Either<Failure, User>>();
    when(() => repository.switchProfile(UserRole.workshop, 'u1'))
        .thenAnswer((_) => pending.future);
    final switching = auth.switchProfile(UserRole.workshop);
    expect(gate.snapshot.blocked, isTrue);
    expect(auth.state.profileTransition, ProfileTransition.switching);
    pending.complete(Right(workshop));
    expect(await switching, isNull);
    expect(auth.state.user!.id, 'u1');
    expect(auth.state.user!.role, UserRole.workshop);
    expect(auth.state.profileRevision, 1);
    expect(gate.snapshot.role, 'WORKSHOP');
    expect(gate.snapshot.blocked, isFalse);
  });
  test(
      'ambiguous offline failure stays blocked until synchronization determines server profile',
      () async {
    when(() => repository.switchProfile(UserRole.workshop, 'u1'))
        .thenAnswer((_) async => const Left(NetworkFailure()));
    await auth.switchProfile(UserRole.workshop);
    expect(auth.state.profileTransition, ProfileTransition.failed);
    expect(gate.snapshot.blocked, isTrue);
    when(() => repository.synchronizeProfile('u1'))
        .thenAnswer((_) async => Right(workshop));
    await auth.synchronizeActiveProfile();
    expect(auth.state.profileTransition, ProfileTransition.idle);
    expect(auth.state.user!.role, UserRole.workshop);
    expect(gate.snapshot.blocked, isFalse);
  });
  test('active publish prevents the profile endpoint from being called',
      () async {
    final cancel = CancelToken();
    gate.attach(cancel, writing: true);
    expect(await auth.switchProfile(UserRole.workshop), contains('envíos'));
    verifyNever(() => repository.switchProfile(any(), any()));
    expect(auth.state.profileRevision, 0);
    gate.release(cancel);
  });
  test(
      'sequential store/taller/store transitions start a new private generation each time',
      () async {
    when(() => repository.switchProfile(UserRole.workshop, 'u1'))
        .thenAnswer((_) async => Right(workshop));
    when(() => repository.switchProfile(UserRole.store, 'u1'))
        .thenAnswer((_) async => const Right(storeUser));
    await auth.switchProfile(UserRole.workshop);
    await auth.switchProfile(UserRole.store);
    expect(auth.state.profileRevision, 2);
    expect(auth.state.user, storeUser);
  });
  test('resume adopts server profile and invalidates private generation',
      () async {
    when(() => repository.synchronizeProfile('u1'))
        .thenAnswer((_) async => Right(workshop));
    await auth.refreshUser();
    expect(auth.state.user!.role, UserRole.workshop);
    expect(auth.state.profileRevision, 1);
  });
  test('late synchronization cannot repopulate a logged out session', () async {
    final pending = Completer<Either<Failure, User>>();
    when(() => repository.synchronizeProfile('u1'))
        .thenAnswer((_) => pending.future);
    final operation = auth.synchronizeActiveProfile();
    auth.replaceState(const AuthState(status: AuthStatus.unauthenticated));
    pending.complete(Right(workshop));
    await operation;
    expect(auth.state.user, isNull);
    expect(auth.state.profileRevision, 0);
  });
}

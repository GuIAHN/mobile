import '../../../../core/domain/usecases/account_memory_usecases.dart';
import '../../domain/usecases/social_login_usecase.dart';
import '../../domain/usecases/restore_account_usecase.dart';
import '../../domain/usecases/request_account_deletion_usecase.dart';
import '../../domain/usecases/remove_device_token_usecase.dart';
import '../../domain/usecases/register_store_usecase.dart';
import '../../domain/usecases/register_mechanic_usecase.dart';
import '../../domain/usecases/register_device_token_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../../../core/domain/repositories/session_lifecycle.dart';
import '../../../../core/domain/repositories/account_storage.dart';
import 'dart:async';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/session/profile_transport_gate.dart';
import '../../domain/usecases/switch_profile_usecase.dart';
import '../../domain/usecases/synchronize_profile_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/enums/account_status.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/notifications/push_notifications_service.dart';
import '../../../../core/domain/entities/user.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../../domain/entities/store_coverage_config.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../domain/usecases/upload_avatar_usecase.dart';
import '../../../../core/domain/entities/user_car.dart';
import '../../../../core/session/auth_state.dart';

/// Notifier that manages the app's authentication state (login and registration).
class AuthNotifier extends StateNotifier<AuthState> {
  final LoginUseCase _loginUseCase;
  final RegisterUseCase _registerUseCase;
  final UpdateProfileUseCase _updateProfileUseCase;
  final UploadAvatarUseCase _uploadAvatarUseCase;
  late final GetCurrentUserUseCase _getCurrentUser =
      GetCurrentUserUseCase(_authRepository);
  late final LogoutUseCase _logout = LogoutUseCase(_authRepository);
  late final RegisterDeviceTokenUseCase _registerDeviceToken =
      RegisterDeviceTokenUseCase(_authRepository);
  late final RegisterMechanicUseCase _registerMechanic =
      RegisterMechanicUseCase(_authRepository);
  late final RegisterStoreUseCase _registerStore =
      RegisterStoreUseCase(_authRepository);
  late final RemoveDeviceTokenUseCase _removeDeviceToken =
      RemoveDeviceTokenUseCase(_authRepository);
  late final RequestAccountDeletionUseCase _requestAccountDeletion =
      RequestAccountDeletionUseCase(_authRepository);
  late final RestoreAccountUseCase _restoreAccount =
      RestoreAccountUseCase(_authRepository);
  late final SocialLoginUseCase _socialLogin =
      SocialLoginUseCase(_authRepository);
  final AuthRepository _authRepository;
  final AccountSessionMemoryUseCase _sessionMemory;
  final SocketService? _socketService;
  final SessionLifecycle? _tokenRefreshCoordinator;
  StreamSubscription<Map<String, dynamic>>? _notificationSub;
  StreamSubscription<void>? _sessionInvalidatedSub;
  Future<void>? _deviceTokenSyncInFlight;
  final SwitchProfileUseCase? _switchProfileUseCase;
  final SynchronizeProfileUseCase? _synchronizeProfileUseCase;
  final ProfileTransportGate? _profileGate;
  StreamSubscription<void>? _profileMismatchSub;
  Future<void>? _profileSync;
  int _userRevision = 0;
  void Function()? _stopProfileRecoveryListener;

  static const _accountStatusTipos = {'user.approved', 'user.rejected'};

  AuthNotifier({
    required LoginUseCase loginUseCase,
    required RegisterUseCase registerUseCase,
    required UpdateProfileUseCase updateProfileUseCase,
    required UploadAvatarUseCase uploadAvatarUseCase,
    required AuthRepository authRepository,
    required AccountStorage secureStorage,
    SwitchProfileUseCase? switchProfileUseCase,
    SynchronizeProfileUseCase? synchronizeProfileUseCase,
    ProfileTransportGate? profileGate,
    SocketService? socketService,
    SessionLifecycle? tokenRefreshCoordinator,
  })  : _loginUseCase = loginUseCase,
        _registerUseCase = registerUseCase,
        _updateProfileUseCase = updateProfileUseCase,
        _uploadAvatarUseCase = uploadAvatarUseCase,
        _authRepository = authRepository,
        _sessionMemory = AccountSessionMemoryUseCase(secureStorage),
        _switchProfileUseCase = switchProfileUseCase,
        _synchronizeProfileUseCase = synchronizeProfileUseCase,
        _profileGate = profileGate,
        _socketService = socketService,
        _tokenRefreshCoordinator = tokenRefreshCoordinator,
        super(const AuthState.initial()) {
    _stopProfileRecoveryListener = addListener((next) {
      if (next.isAuthenticated &&
          next.profileTransition == ProfileTransition.idle &&
          _profileGate?.snapshot.blocked == true) {
        scheduleMicrotask(() {
          if (mounted) unawaited(synchronizeActiveProfile());
        });
      }
    }, fireImmediately: false);
    checkAuthStatus();
    _profileMismatchSub = profileGate?.onMismatch.listen((_) {
      _socketService?.disconnect();
      if (state.isAuthenticated) unawaited(synchronizeActiveProfile());
    });
    _notificationSub = _socketService?.onNotification.listen((data) {
      if (_accountStatusTipos.contains(data['tipo'])) {
        refreshUser();
      }
    });
    _sessionInvalidatedSub =
        tokenRefreshCoordinator?.onSessionInvalidated.listen((_) {
      _userRevision++;
      _profileGate?.endSession();
      _socketService?.disconnect();
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        user: null,
        errorMessage: 'Tu sesión expiró. Inicia sesión nuevamente.',
      );
    });
  }

  /// Refetches the current user silently (no loading state) to reflect
  /// server-side changes such as account approval/rejection in real time.
  Future<void> refreshUser() async {
    if (!state.isAuthenticated ||
        state.profileTransition != ProfileTransition.idle) {
      return;
    }
    if (state.user?.role.isStore == true ||
        state.user?.role.isWorkshop == true) {
      if (_synchronizeProfileUseCase != null) return synchronizeActiveProfile();
    }
    final revision = _userRevision;
    final result = await _getCurrentUser();
    if (!mounted || revision != _userRevision || !state.isAuthenticated) return;
    result.fold((_) {}, (user) => state = state.copyWith(user: user));
  }

  /// Adding a profile preserves account identity, active role and credentials.
  void updateAvailableProfiles(AccountProfiles profiles,
      {required String userId}) {
    if (!mounted || !state.isAuthenticated || state.user?.id != userId) return;
    state = state.copyWith(user: state.user!.copyWith(profiles: profiles));
    if (profiles.active != null && profiles.active != state.user!.role) {
      unawaited(synchronizeActiveProfile());
    }
  }

  void _acceptUserContext(User user) {
    _profileGate?.acceptContext(userId: user.id, role: user.role.value);
  }

  /// Access-token-only switch. No refresh-token/device/account replacement.
  Future<String?> switchProfile(UserRole profile) async {
    final user = state.user;
    if (!state.isAuthenticated ||
        user == null ||
        _switchProfileUseCase == null ||
        user.isPendingDeletion ||
        user.profiles?.has(profile) != true) {
      return 'Este perfil no está disponible para tu cuenta.';
    }
    if (state.profileTransition != ProfileTransition.idle ||
        _profileSync != null ||
        _socketService?.hasPendingSends == true ||
        _profileGate?.beginTransition() == false) {
      return 'Espera a que terminen los envíos antes de cambiar de perfil.';
    }
    final revision = ++_userRevision;
    _socketService?.disconnect();
    state = state.copyWith(
        profileTransition: ProfileTransition.switching, profileError: null);
    final result = await _switchProfileUseCase(profile, user.id);
    if (!mounted || revision != _userRevision) return 'La sesión cambió.';
    return result.fold((failure) {
      // The server may have committed before a timeout. Keep private screens
      // hidden until a coherent token + /me pair can be read again.
      state = state.copyWith(
          profileTransition: ProfileTransition.failed,
          profileError: failure.message);
      return failure.message;
    }, (updated) {
      _finishProfileTransition(updated);
      return null;
    });
  }

  Future<void> synchronizeActiveProfile() {
    final running = _profileSync;
    if (running != null) return running;
    final user = state.user;
    if (!state.isAuthenticated ||
        user == null ||
        _switchProfileUseCase == null ||
        state.profileTransition == ProfileTransition.switching) {
      return Future.value();
    }
    if (state.profileTransition == ProfileTransition.failed) {
      state = state.copyWith(
          profileTransition: ProfileTransition.switching, profileError: null);
    }
    late final Future<void> operation;
    operation = _synchronizeActiveProfile(user).whenComplete(() {
      if (identical(_profileSync, operation)) _profileSync = null;
    });
    _profileSync = operation;
    return operation;
  }

  Future<void> _synchronizeActiveProfile(User original) async {
    final revision = _userRevision;
    final result = await _synchronizeProfileUseCase!(original.id);
    if (!mounted || revision != _userRevision || !state.isAuthenticated) return;
    result.fold((failure) {
      if (_profileGate?.snapshot.blocked == true ||
          state.profileTransition == ProfileTransition.failed) {
        _socketService?.disconnect();
        state = state.copyWith(
            profileTransition: ProfileTransition.failed,
            profileError: failure.message);
      }
    }, (user) {
      if (original.role != user.role ||
          _profileGate?.snapshot.blocked == true ||
          state.profileTransition == ProfileTransition.failed) {
        _userRevision++;
        _socketService?.disconnect();
        _finishProfileTransition(user);
      } else {
        _acceptUserContext(user);
        state = state.copyWith(user: user);
      }
    });
  }

  void _finishProfileTransition(User user) {
    _acceptUserContext(user);
    state = state.copyWith(
        user: user,
        profileTransition: ProfileTransition.idle,
        profileError: null,
        errorMessage: null,
        profileRevision: state.profileRevision + 1);
  }

  @override
  void dispose() {
    _stopProfileRecoveryListener?.call();
    _profileMismatchSub?.cancel();
    _notificationSub?.cancel();
    _sessionInvalidatedSub?.cancel();
    super.dispose();
  }

  /// Helper genérico para ejecutar llamadas de autenticación/registro.
  Future<void> _runAuthAction(
      Future<Either<Failure, User>> Function() action) async {
    final revision = ++_userRevision;
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    final result = await action();
    if (!mounted || revision != _userRevision) return;
    result.fold(
      (failure) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: failure.message,
        );
      },
      (user) {
        _acceptUserContext(user);
        _tokenRefreshCoordinator?.markSessionActive();
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
        );
        _syncDeviceToken();
      },
    );
  }

  /// Runs a provider application without turning it into an authenticated
  /// session. Provider accounts must be reviewed before entering the app.
  Future<void> _runProviderRegistration(
      Future<Either<Failure, User>> Function() action) async {
    final revision = ++_userRevision;
    state = const AuthState(status: AuthStatus.loading);
    final result = await action();
    if (!mounted || revision != _userRevision) return;
    result.fold(
      (failure) {
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: failure.message,
        );
      },
      (user) {
        state = AuthState(
          status: AuthStatus.providerRegistrationSucceeded,
          user: user,
        );
      },
    );
  }

  /// Syncs the device token to the backend for push notifications
  Future<void> _syncDeviceToken() {
    final inFlight = _deviceTokenSyncInFlight;
    if (inFlight != null) return inFlight;

    late final Future<void> operation;
    operation = _performDeviceTokenSync().whenComplete(() {
      if (identical(_deviceTokenSyncInFlight, operation)) {
        _deviceTokenSyncInFlight = null;
      }
    });
    _deviceTokenSyncInFlight = operation;
    return operation;
  }

  Future<void> _performDeviceTokenSync() async {
    try {
      final token = await PushNotificationsService.getToken();
      final userId = state.user?.id;
      if (token == null || userId == null) return;
      if (await _sessionMemory.isDeviceTokenSynced(
        userId: userId,
        token: token,
      )) {
        return;
      }

      final result = await _registerDeviceToken(
        token,
        deviceOs: kIsWeb ? 'web' : defaultTargetPlatform.name,
      );
      await result.fold(
        (_) async {},
        (_) => _sessionMemory.markDeviceTokenSynced(
          userId: userId,
          token: token,
        ),
      );
    } catch (_) {
      // Ignore errors for token sync
    }
  }

  /// Checks the current authentication status and loads the user if token exists.
  Future<void> checkAuthStatus() async {
    final revision = ++_userRevision;
    final hasToken = await _sessionMemory.hasToken();
    if (!mounted || revision != _userRevision) return;
    if (!hasToken) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    state = state.copyWith(status: AuthStatus.loading);
    final result = await _getCurrentUser();
    if (!mounted || revision != _userRevision) return;
    result.fold(
      (failure) {
        if (failure is UnauthorizedFailure) {
          _sessionMemory.clearTokens();
          state = state.copyWith(
            status: AuthStatus.unauthenticated,
            errorMessage: failure.message,
          );
        } else {
          state = state.copyWith(
            status: AuthStatus.error,
            errorMessage: failure.message,
          );
        }
      },
      (user) {
        _acceptUserContext(user);
        _tokenRefreshCoordinator?.markSessionActive();
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
        );
        _syncDeviceToken();
        if (user.profiles != null) {
          _profileGate?.quarantine();
          unawaited(synchronizeActiveProfile());
        }
      },
    );
  }

  /// Executes login with email and password.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _runAuthAction(
        () => _loginUseCase(LoginParams(email: email, password: password)));
  }

  /// Executes social login.
  Future<Either<Failure, User>> socialLogin({
    required String idToken,
    required String provider,
  }) async {
    final revision = ++_userRevision;
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    final result = await _socialLogin(
      idToken: idToken,
      provider: provider,
    );
    if (!mounted || revision != _userRevision) return result;
    result.fold(
      (failure) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage:
              failure is SocialNotRegisteredFailure ? null : failure.message,
        );
      },
      (user) {
        _acceptUserContext(user);
        _tokenRefreshCoordinator?.markSessionActive();
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
        );
        _syncDeviceToken();
      },
    );
    return result;
  }

  /// Executes user registration.
  Future<void> register({
    required String email,
    String? password,
    required String name,
    required String role,
    String? phone,
    String? idToken,
    String? provider,
    required bool acceptedTerms,
  }) async {
    await _runAuthAction(
      () => _registerUseCase(
        RegisterParams(
          email: email,
          password: password,
          name: name,
          role: role,
          phone: phone,
          idToken: idToken,
          provider: provider,
          acceptedTerms: acceptedTerms,
        ),
      ),
    );
  }

  /// Executes mechanic or workshop registration.
  Future<void> registerMechanic({
    required String email,
    String? password,
    required String name,
    required String phone,
    required double latitude,
    required double longitude,
    required String description,
    required bool isWorkshop,
    required String identification,
    required List<String> specialtyIds,
    String? idToken,
    String? provider,
    required bool acceptedTerms,
    String? idPhotoPath,
    String? rifPhotoPath,
  }) async {
    await _runProviderRegistration(
      () => _registerMechanic(
        email: email,
        password: password,
        name: name,
        phone: phone,
        latitude: latitude,
        longitude: longitude,
        description: description,
        isWorkshop: isWorkshop,
        identification: identification,
        specialtyIds: specialtyIds,
        idToken: idToken,
        provider: provider,
        acceptedTerms: acceptedTerms,
        idPhotoPath: idPhotoPath,
        rifPhotoPath: rifPhotoPath,
      ),
    );
  }

  /// Executes store and catalog registration.
  Future<void> registerStore({
    required String email,
    String? password,
    required String name,
    required String phone,
    required double latitude,
    required double longitude,
    required String address,
    required String rif,
    required StoreCoverageConfig coverage,
    required bool hasDelivery,
    String? idToken,
    String? provider,
    required bool acceptedTerms,
    required String rifPhotoPath,
  }) async {
    await _runProviderRegistration(
      () => _registerStore(
        email: email,
        password: password,
        name: name,
        phone: phone,
        latitude: latitude,
        longitude: longitude,
        address: address,
        rif: rif,
        coverage: coverage,
        hasDelivery: hasDelivery,
        idToken: idToken,
        provider: provider,
        acceptedTerms: acceptedTerms,
        rifPhotoPath: rifPhotoPath,
      ),
    );
  }

  /// Clears the current error.
  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(
        status: AuthStatus.initial,
        errorMessage: null,
      );
    }
  }

  /// Leaves the provider registration confirmation ready for a fresh login.
  void finishProviderRegistration() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Logs out by calling repository logout (invalidating server session & clearing secure tokens)
  /// and updating authentication state to unauthenticated.
  Future<void> logout() async {
    _userRevision++;
    _profileGate?.endSession();
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    // Cortar primero la sala personal y todas las conversaciones de la cuenta
    // saliente. No mantener el socket vivo mientras el logout HTTP responde.
    _socketService?.disconnect();
    await _tokenRefreshCoordinator?.endSession();
    // If login/startup is still registering this device, let it finish before
    // removing the token so a late upsert cannot recreate it after logout.
    await _deviceTokenSyncInFlight;
    try {
      final token = await PushNotificationsService.getToken();
      if (token != null) {
        await _removeDeviceToken(token);
      }
    } catch (e) {
      // Ignore errors
    }
    // Invalidar también en FCM: si el backend no estuvo disponible, el token
    // anterior deja de ser un destino válido de todas formas. El siguiente
    // login obtiene y registra uno nuevo para su propio userId.
    await PushNotificationsService.deleteToken();
    await _logout();
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      user: null,
      errorMessage: null,
    );
  }

  /// Schedules deletion while keeping the short-lived access token available
  /// for the recovery endpoint during the grace period.
  Future<Failure?> requestAccountDeletion({String? password}) async {
    final result = await _requestAccountDeletion(
      password: password,
    );

    return result.fold(
      (failure) => failure,
      (purgeAt) {
        _socketService?.disconnect();
        final user = state.user;
        if (user != null) {
          state = state.copyWith(
            status: AuthStatus.authenticated,
            user: user.copyWith(
              accountStatus: AccountStatus.pendingDeletion,
              deletionRequestedAt: DateTime.now().toUtc(),
              deletionScheduledAt: purgeAt,
            ),
            errorMessage: null,
          );
        }
        return null;
      },
    );
  }

  /// Restores the account and clears the now-stale pending-status JWT. The
  /// existing router then asks the user to authenticate with a fresh token.
  Future<Failure?> restoreAccount() async {
    final result = await _restoreAccount();
    return result.fold(
      (failure) => failure,
      (_) async {
        await logout();
        return null;
      },
    );
  }

  /// Uploads the photo at [filePath] and updates the user's avatar.
  Future<void> updateProfilePhoto(String filePath) async {
    final revision = _userRevision;
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    final result = await _uploadAvatarUseCase(filePath);
    if (!mounted || revision != _userRevision) return;
    result.fold(
      (failure) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          errorMessage: failure.message,
        );
      },
      (updatedUser) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: _mergeUpdatedProfile(updatedUser),
        );
      },
    );
  }

  /// Updates the current user's profile details.
  Future<void> updateProfile({
    String? name,
    String? phone,
    String? description,
    double? latitude,
    double? longitude,
  }) async {
    final revision = _userRevision;
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    final result = await _updateProfileUseCase(
      name: name,
      phone: phone,
      description: description,
      latitude: latitude,
      longitude: longitude,
    );
    if (!mounted || revision != _userRevision) return;
    result.fold(
      (failure) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          errorMessage: failure.message,
        );
      },
      (updatedUser) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: _mergeUpdatedProfile(
            updatedUser,
            description: description,
            latitude: latitude,
            longitude: longitude,
          ),
        );
      },
    );
  }

  /// Updates the geographic point used by place-based provider profiles.
  ///
  /// This operation deliberately keeps its loading and failure state local to
  /// the location card so editing a map point does not block the whole profile.
  /// The endpoint response currently omits the PostGIS location, therefore the
  /// submitted coordinates are merged back into the authenticated user cache.
  Future<Failure?> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final revision = _userRevision;
    final result = await _updateProfileUseCase(
      latitude: latitude,
      longitude: longitude,
    );
    if (!mounted || revision != _userRevision) {
      return const ServerFailure(message: 'La sesión cambió.');
    }
    return result.fold(
      (failure) => failure,
      (updatedUser) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: _mergeUpdatedProfile(
            updatedUser,
            latitude: latitude,
            longitude: longitude,
          ),
          errorMessage: null,
        );
        return null;
      },
    );
  }

  User _mergeUpdatedProfile(
    User updatedUser, {
    double? latitude,
    double? longitude,
    String? description,
  }) {
    final cachedUser = state.user;
    return updatedUser.copyWith(
      latitude: latitude ?? updatedUser.latitude ?? cachedUser?.latitude,
      longitude: longitude ?? updatedUser.longitude ?? cachedUser?.longitude,
      description:
          description ?? updatedUser.description ?? cachedUser?.description,
      cars: updatedUser.cars ?? cachedUser?.cars,
      profiles: updatedUser.profiles ?? cachedUser?.profiles,
    );
  }

  /// Adds a new car to the cached user profile to maintain sync without refetching.
  void addUserCar(UserCar car) {
    if (state.user != null) {
      final updatedCars = List<UserCar>.from(state.user!.cars ?? [])..add(car);
      state = state.copyWith(user: state.user!.copyWith(cars: updatedCars));
    }
  }

  /// Removes a car from the cached user profile.
  void removeUserCar(String carId) {
    if (state.user != null && state.user!.cars != null) {
      final updatedCars =
          state.user!.cars!.where((c) => c.id != carId).toList();
      state = state.copyWith(user: state.user!.copyWith(cars: updatedCars));
    }
  }
}

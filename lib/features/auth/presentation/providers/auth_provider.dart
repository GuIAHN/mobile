import '../../../../core/di/auth_dependencies.dart';
export '../../../../core/di/auth_dependencies.dart';
import '../../../../core/di/profile_dependencies.dart';
export '../../../../core/di/profile_dependencies.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/session/auth_state.dart';
import '../../../../core/session/profile_transport_gate.dart';
import 'auth_notifier.dart';
export 'auth_notifier.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/di/account_session_dependencies.dart';

/// Main auth state provider. Consumed by login and registration screens.
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    loginUseCase: ref.watch(loginUseCaseProvider),
    registerUseCase: ref.watch(registerUseCaseProvider),
    updateProfileUseCase: ref.watch(updateProfileUseCaseProvider),
    uploadAvatarUseCase: ref.watch(uploadAvatarUseCaseProvider),
    authRepository: ref.watch(authRepositoryProvider),
    secureStorage: ref.watch(accountStorageProvider),
    socketService: ref.watch(socketServiceProvider),
    tokenRefreshCoordinator: ref.watch(sessionLifecycleProvider),
    switchProfileUseCase: ref.watch(switchProfileUseCaseProvider),
    synchronizeProfileUseCase: ref.watch(synchronizeProfileUseCaseProvider),
    profileGate: ref.read(profileTransportGateProvider.notifier),
  );
});

/// Finaliza la sesión local después de un cambio de contraseña exitoso.
///
/// El backend invalida todos los refresh tokens al actualizar la contraseña,
/// por lo que mantener la app como autenticada dejaría credenciales obsoletas
/// hasta que expire el access token actual.
final passwordChangeSessionHandlerProvider =
    Provider<Future<void> Function()>((ref) {
  return () => ref.read(authProvider.notifier).logout();
});

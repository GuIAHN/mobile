import 'package:equatable/equatable.dart';
import '../domain/entities/user.dart';

/// Estado posible para la pantalla de login.
enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  providerRegistrationSucceeded,
  error,
}

enum ProfileTransition { idle, switching, failed }

/// Estado inmutable de la UI de autenticación.
class AuthState extends Equatable {
  final ProfileTransition profileTransition;
  final int profileRevision;
  final String? profileError;
  final AuthStatus status;
  final User? user;
  final String? errorMessage;

  const AuthState({
    this.profileTransition = ProfileTransition.idle,
    this.profileRevision = 0,
    this.profileError,
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
  });

  const AuthState.initial() : this();

  AuthState copyWith({
    ProfileTransition? profileTransition,
    int? profileRevision,
    Object? profileError = _sentinel,
    AuthStatus? status,
    User? user,
    Object? errorMessage = _sentinel,
  }) {
    return AuthState(
      profileTransition: profileTransition ?? this.profileTransition,
      profileRevision: profileRevision ?? this.profileRevision,
      profileError: profileError == _sentinel
          ? this.profileError
          : profileError as String?,
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage == _sentinel
          ? this.errorMessage
          : errorMessage as String?,
    );
  }

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isProviderRegistrationSucceeded =>
      status == AuthStatus.providerRegistrationSucceeded;
  @override
  List<Object?> get props => [
        status,
        user,
        errorMessage,
        profileTransition,
        profileRevision,
        profileError
      ];
}

const _sentinel = Object();

import '../../../../core/domain/usecases/account_memory_usecases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/account_session_dependencies.dart';

/// Provider que gestiona el estado del onboarding (página actual).
final onboardingPageProvider =
    StateNotifierProvider<OnboardingPageNotifier, int>((ref) {
  return OnboardingPageNotifier(ref.read(onboardingMemoryUseCaseProvider));
});

/// Notifier para la página actual del onboarding.
class OnboardingPageNotifier extends StateNotifier<int> {
  final OnboardingMemoryUseCase _useCase;

  OnboardingPageNotifier(this._useCase) : super(0);

  /// Cambia la página actual.
  void setPage(int page) => state = page;

  /// Marca el onboarding como visto y persiste el flag.
  Future<void> markAsSeen() async {
    await _useCase.markAsSeen();
  }
}

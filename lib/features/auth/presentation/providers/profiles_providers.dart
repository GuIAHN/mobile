import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/enums/account_status.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../../domain/entities/second_profile_draft.dart';
import '../../domain/usecases/create_second_profile_usecase.dart';
import 'auth_provider.dart';

final accountProfilesSummaryProvider =
    FutureProvider.autoDispose<AccountProfiles>((ref) async {
  final identity = ref.watch(
      authProvider.select((state) => (state.user?.id, state.user?.profiles)));
  if (identity.$2 != null) return identity.$2!;
  final result = await ref.watch(getAccountProfilesUseCaseProvider)();
  return result.fold((failure) => throw failure, (profiles) => profiles);
});
final selectableProfilesProvider =
    FutureProvider.autoDispose<AccountProfiles>((ref) async {
  final result = await ref.watch(getAccountProfilesUseCaseProvider)();
  return result.fold((failure) => throw failure, (profiles) => profiles);
});

class ProfileCreationState {
  const ProfileCreationState({this.saving = false, this.created, this.error});
  final bool saving;
  final AccountProfiles? created;
  final Failure? error;
  String? get errorMessage => error?.message;
}

final profileCreationProvider = StateNotifierProvider.autoDispose
    .family<ProfileCreationController, ProfileCreationState, String>(
        (ref, userId) => ProfileCreationController(
            userId: userId,
            useCase: ref.watch(createSecondProfileUseCaseProvider),
            canContinue: () {
              final session = ref.read(authProvider);
              return session.isAuthenticated &&
                  session.user?.id == userId &&
                  session.user?.accountStatus == AccountStatus.active;
            },
            onCreated: (profiles) => ref
                .read(authProvider.notifier)
                .updateAvailableProfiles(profiles, userId: userId)));

class ProfileCreationController extends StateNotifier<ProfileCreationState> {
  ProfileCreationController(
      {required this.userId,
      required this.useCase,
      required this.canContinue,
      required this.onCreated})
      : super(const ProfileCreationState());
  final String userId;
  final CreateSecondProfileUseCase useCase;
  final bool Function() canContinue;
  final void Function(AccountProfiles) onCreated;
  Future<bool> submit(SecondProfileDraft draft) async {
    if (state.saving || !canContinue()) return false;
    state = const ProfileCreationState(saving: true);
    try {
      final result = await useCase(draft);
      if (!mounted || !canContinue()) return false;
      return result.fold((failure) {
        state = ProfileCreationState(error: failure);
        return false;
      }, (profiles) {
        onCreated(profiles);
        state = ProfileCreationState(created: profiles);
        return true;
      });
    } catch (_) {
      if (mounted) {
        state = const ProfileCreationState(error: UnexpectedFailure());
      }
      return false;
    }
  }
}

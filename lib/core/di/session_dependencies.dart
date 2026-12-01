import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../session/auth_state.dart';
import '../session/account_actions.dart';

final sessionStateProvider =
    Provider<AuthState>((ref) => ref.watch(authProvider));
final accountActionsProvider = Provider<AccountActions>((ref) => AccountActions(
      logout: () => ref.read(authProvider.notifier).logout(),
      addUserCar: (car) => ref.read(authProvider.notifier).addUserCar(car),
      removeUserCar: (id) => ref.read(authProvider.notifier).removeUserCar(id),
      updateLocation: ({required latitude, required longitude}) => ref
          .read(authProvider.notifier)
          .updateLocation(latitude: latitude, longitude: longitude),
    ));

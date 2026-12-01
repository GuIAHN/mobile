import '../domain/entities/user_car.dart';
import '../error/failures.dart';

/// Shared session commands. Concrete authentication state remains in auth.
class AccountActions {
  const AccountActions(
      {required this.logout,
      required this.addUserCar,
      required this.removeUserCar,
      required this.updateLocation});
  final Future<void> Function() logout;
  final void Function(UserCar car) addUserCar;
  final void Function(String carId) removeUserCar;
  final Future<Failure?> Function(
      {required double latitude, required double longitude}) updateLocation;
}

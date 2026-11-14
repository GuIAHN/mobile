import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'profile_generation_provider.dart';
import 'session_generation_provider.dart';
import '../domain/entities/user_car.dart';

final searchVehicleProvider = StateProvider<UserCar?>((ref) {
  ref.watch(sessionGenerationProvider);
  return null;
}, dependencies: [profileGenerationProvider, sessionGenerationProvider]);
final searchVehicleModelIdProvider = StateProvider<String?>((ref) {
  ref.watch(sessionGenerationProvider);
  return null;
}, dependencies: [profileGenerationProvider, sessionGenerationProvider]);

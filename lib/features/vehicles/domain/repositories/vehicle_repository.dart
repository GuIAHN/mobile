import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/brand.dart';
import '../../../../core/domain/entities/car_model.dart';
import '../../../../core/domain/entities/user_car.dart';

/// Repository contract for brands, models, and vehicle garage.
abstract class VehicleRepository {
  /// Fetches all available vehicle brands.
  Future<Either<Failure, List<Brand>>> getBrands();

  /// Fetches all models for a specific brand.
  Future<Either<Failure, List<CarModel>>> getBrandModels(String brandId);

  /// Registers a car in the user's garage.
  Future<Either<Failure, UserCar>> addCarToGarage({
    required String modelId,
    required int year,
    String? motor,
    String? placa,
    String? color,
  });

  /// Fetches all cars from the user's garage.
  Future<Either<Failure, List<UserCar>>> getUserCars();

  /// Deletes a car from the user's garage.
  Future<Either<Failure, void>> deleteCarFromGarage(String carId);
}

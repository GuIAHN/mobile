import '../entities/ally_benefits.dart';

class GetCurrentAllyMonthUseCase {
  final AllyBenefitsRepository _repository;
  const GetCurrentAllyMonthUseCase(this._repository);

  Future<CurrentAllyMonth> call() => _repository.currentMonth();
}

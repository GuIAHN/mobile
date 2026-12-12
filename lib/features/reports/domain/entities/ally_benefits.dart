class CurrentAllyMonth {
  final String period;
  final Duration refreshAfter;
  final AllyBenefit? benefit;

  const CurrentAllyMonth(
      {required this.period,
      required this.refreshAfter,
      required this.benefit});
}

class AllyBenefit {
  final String baseUsd;
  final String rewardUsd;
  final int purchases;

  const AllyBenefit(
      {required this.baseUsd,
      required this.rewardUsd,
      required this.purchases});
}

abstract class AllyBenefitsRepository {
  Future<CurrentAllyMonth> currentMonth();
}

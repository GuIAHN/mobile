class CurrentAllyMonth {
  final String period;
  final Duration refreshAfter;
  final AllyBenefit? benefit;
  final AllyInvitation? invitation;

  const CurrentAllyMonth(
      {required this.period,
      required this.refreshAfter,
      required this.benefit,
      this.invitation});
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

class AllyInvitation {
  final String id;
  final String termsVersion;
  final String text;

  const AllyInvitation(
      {required this.id, required this.termsVersion, required this.text});
}

abstract class AllyBenefitsRepository {
  Future<void> acceptInvitation(AllyInvitation invitation);
  Future<CurrentAllyMonth> currentMonth();
}

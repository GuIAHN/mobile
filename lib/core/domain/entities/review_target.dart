import 'package:equatable/equatable.dart';
import '../enums/review_target_profile.dart';

/// The account alone is insufficient to identify a provider's reputation.
class ReviewTarget extends Equatable {
  const ReviewTarget(this.userId, this.profile);
  final String userId;
  final ReviewTargetProfile profile;
  @override
  List<Object> get props => [userId, profile];
}

import 'package:equatable/equatable.dart';
import '../enums/user_role.dart';

class AccountProfiles extends Equatable {
  const AccountProfiles(
      {this.active,
      this.storeId,
      this.workshopId,
      this.workshopVerified = false});
  final UserRole? active;
  final String? storeId;
  final String? workshopId;
  final bool workshopVerified;
  bool get hasBoth => storeId != null && workshopId != null;
  bool has(UserRole role) => role == UserRole.store
      ? storeId != null
      : role == UserRole.workshop && workshopId != null;
  @override
  List<Object?> get props => [active, storeId, workshopId, workshopVerified];
}

import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/domain/entities/account_profiles.dart';

class AccountProfilesModel extends AccountProfiles {
  const AccountProfilesModel(
      {super.active, super.storeId, super.workshopId, super.workshopVerified});
  factory AccountProfilesModel.fromJson(Map<String, dynamic> json) {
    String? id(Object? value) {
      final raw = value is Map ? value['id'] : null;
      return raw is String && raw.trim().isNotEmpty ? raw : null;
    }

    final active = UserRole.fromString(json['active']?.toString());
    return AccountProfilesModel(
        active: const [UserRole.store, UserRole.workshop].contains(active)
            ? active
            : null,
        storeId: id(json['store']),
        workshopId: id(json['workshop']),
        workshopVerified:
            json['workshop'] is Map && json['workshop']['verified'] == true);
  }
}

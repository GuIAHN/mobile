import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/token_refresh_coordinator.dart';
import '../../domain/entities/store_coverage_config.dart';
import '../models/account_profiles_model.dart';
import '../models/user_model.dart';

class ProfilesRemoteDataSource {
  ProfilesRemoteDataSource(this.client, this.credentials);
  final DioClient client;
  final TokenRefreshCoordinator credentials;
  Future<AccountProfilesModel> getProfiles() async {
    final response =
        await client.get<Map<String, dynamic>>('users/me/profiles');
    return AccountProfilesModel.fromJson(response.data!);
  }

  Future<AccountProfilesModel> _add(
      String path, Map<String, dynamic> data) async {
    final response = await client.post<Map<String, dynamic>>(path, data: data);
    return AccountProfilesModel.fromJson(response.data!);
  }

  Future<AccountProfilesModel> addWorkshop(
          {String? description, List<String> specialtyIds = const []}) =>
      _add('users/me/profiles/workshop', {
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'specialtyIds': specialtyIds,
      });
  Future<AccountProfilesModel> addStore(
          {required String address,
          required bool hasDelivery,
          required StoreCoverageConfig coverage}) =>
      _add('users/me/profiles/store', {
        'address': address.trim(),
        'hasDelivery': hasDelivery,
        'coverage': {
          'servesAllBrands': coverage.servesAllBrands,
          'brandIds': coverage.brandIds,
          'sparePartsTypes': coverage.sparePartsTypes,
          'subcategoryIds': coverage.subcategoryIds
        }
      });
  Future<UserModel> switchProfile(UserRole profile, String userId) async =>
      UserModel.fromJson(
          await credentials.switchProfile(profile.value, userId: userId));
  Future<UserModel> synchronizeProfile(String userId) async =>
      UserModel.fromJson(await credentials.synchronizeProfile(userId: userId));
}

import '../../../../core/network/dio_client.dart';
import '../../../../core/data/models/store_seller_model.dart';

class StoreSellersRemoteDataSource {
  StoreSellersRemoteDataSource(this.client);
  final DioClient client;
  Future<List<StoreSellerModel>> list() async {
    final response = await client.get<List<dynamic>>('stores/me/sellers');
    return response.data!
        .map((item) =>
            StoreSellerModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<StoreSellerModel> save(String name, {String? id}) async {
    final response = id == null
        ? await client.post<Map<String, dynamic>>('stores/me/sellers',
            data: {'name': name})
        : await client.patch<Map<String, dynamic>>('stores/me/sellers/$id',
            data: {'name': name});
    return StoreSellerModel.fromJson(response.data!);
  }

  Future<void> remove(String id) async {
    await client.delete('stores/me/sellers/$id');
  }

  Future<void> assign(String offerId, String? sellerId) async {
    await client.patch('offers/$offerId/seller', data: {'sellerId': sellerId});
  }
}

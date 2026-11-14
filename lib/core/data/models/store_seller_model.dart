import '../../domain/entities/store_seller.dart';

class StoreSellerModel extends StoreSeller {
  const StoreSellerModel(
      {required super.id, required super.name, super.deleted});
  factory StoreSellerModel.fromJson(Map<String, dynamic> json) =>
      StoreSellerModel(
          id: json['id'] as String,
          name: json['name'] as String,
          deleted: json['deleted'] == true || json['deletedAt'] != null);
  static StoreSellerModel? optional(dynamic json) => json is Map
      ? StoreSellerModel.fromJson(Map<String, dynamic>.from(json))
      : null;
}

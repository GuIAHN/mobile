import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/seller_owner.dart';

class SellerSelectionLocalDataSource {
  SellerSelectionLocalDataSource(this.storage);
  final SecureStorage storage;
  Future<String?> read(SellerOwner owner) =>
      storage.getSelectedStoreSeller(owner.accountId, owner.storeId);
  Future<void> write(SellerOwner owner, String? id) =>
      storage.setSelectedStoreSeller(owner.accountId, owner.storeId, id);
}

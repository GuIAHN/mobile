import '../entities/store_dashboard.dart';

abstract class ReportsRepository {
  Future<StoreBillingBalance> getStoreBillingBalance();

  Future<DashboardResponse> getStoreDashboard({String? from, String? to});

  Future<StoreResponseStatus> getStoreResponseStatus();

  Future<DashboardResponse> getProviderDashboard({String? from, String? to});
}

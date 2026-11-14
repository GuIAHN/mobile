import '../../shared/refresh/app_data_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/store_sellers/presentation/store_sellers_scope.dart';
import '../../features/store_sellers/presentation/widgets/store_sellers_sheet.dart';
import '../../features/store_sellers/presentation/widgets/offer_seller_control.dart';
import '../../features/chat/presentation/providers/chat_providers.dart';

class StoreSellersIntegration extends ConsumerWidget {
  const StoreSellersIntegration({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) => StoreSellersScope(
      management: (_) => StoreSellersEntry(onChanged: () {
            ref
                .read(appDataRefreshProvider.notifier)
                .refresh({AppDataArea.salesMetrics});
            ref.invalidate(requestDetailProvider);
            ref.invalidate(storeSalesRequestsProvider);
            ref.invalidate(storeRequestsByStatusProvider);
          }),
      headerSeller: (offerId, seller, canChange) => OfferSellerControl(
          key: ValueKey('header-$offerId'),
          offerId: offerId,
          seller: seller,
          canChange: canChange,
          compact: true,
          onChanged: () {
            ref
                .read(appDataRefreshProvider.notifier)
                .refresh({AppDataArea.salesMetrics});
            ref.invalidate(requestDetailProvider);
            ref.invalidate(storeSalesRequestsProvider);
            ref.invalidate(storeRequestsByStatusProvider);
            ref.invalidate(chatConversationDetailsProvider);
          }),
      offerSeller: (offerId, seller, canChange) => OfferSellerControl(
          key: ValueKey(offerId),
          offerId: offerId,
          seller: seller,
          canChange: canChange,
          onChanged: () {
            ref
                .read(appDataRefreshProvider.notifier)
                .refresh({AppDataArea.salesMetrics});
            ref.invalidate(requestDetailProvider);
            ref.invalidate(storeSalesRequestsProvider);
            ref.invalidate(storeRequestsByStatusProvider);
            ref.invalidate(chatConversationDetailsProvider);
          }),
      child: child);
}

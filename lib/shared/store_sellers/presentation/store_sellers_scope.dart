import 'package:flutter/material.dart';
import '../../../core/domain/entities/store_seller.dart';

typedef OfferSellerBuilder = Widget Function(
    String offerId, StoreSeller? seller, bool canChange);

/// UI composition contract. It never imports a feature.
class StoreSellersScope extends InheritedWidget {
  const StoreSellersScope(
      {super.key,
      required this.management,
      required this.offerSeller,
      this.headerSeller,
      required super.child});
  final WidgetBuilder management;
  final OfferSellerBuilder offerSeller;
  final OfferSellerBuilder? headerSeller;
  static StoreSellersScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreSellersScope>();
  @override
  bool updateShouldNotify(StoreSellersScope oldWidget) =>
      headerSeller != oldWidget.headerSeller ||
      management != oldWidget.management ||
      offerSeller != oldWidget.offerSeller;
}

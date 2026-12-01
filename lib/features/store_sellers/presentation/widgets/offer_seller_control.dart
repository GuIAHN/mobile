import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/store_sellers_providers.dart';
import 'seller_picker_sheet.dart';

class OfferSellerControl extends ConsumerStatefulWidget {
  const OfferSellerControl(
      {super.key,
      required this.offerId,
      this.seller,
      required this.canChange,
      required this.onChanged,
      this.compact = false});
  final bool compact;
  final String offerId;
  final StoreSeller? seller;
  final bool canChange;
  final VoidCallback onChanged;
  @override
  ConsumerState<OfferSellerControl> createState() => _OfferSellerControlState();
}

class _OfferSellerControlState extends ConsumerState<OfferSellerControl> {
  late StoreSeller? seller = widget.seller;
  late bool canChange = widget.canChange;
  bool busy = false;
  @override
  void didUpdateWidget(OfferSellerControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seller != widget.seller) seller = widget.seller;
    if (oldWidget.canChange != widget.canChange) canChange = widget.canChange;
  }

  Future<void> _change() async {
    final choice =
        await SellerPickerSheet.show(context, selectedId: seller?.id);
    if (!mounted || choice == null || choice.seller?.id == seller?.id) return;
    setState(() => busy = true);
    final success = await ref
        .read(storeSellersControllerProvider.notifier)
        .assign(widget.offerId, choice.seller?.id);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (success) seller = choice.seller;
      final error = ref.read(storeSellersControllerProvider).error;
      if (error is SellerFailure &&
          error.reason == SellerFailureReason.locked) {
        canChange = false;
      }
    });
    widget.onChanged();
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              sellerError(ref.read(storeSellersControllerProvider).error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final actionBusy = ref.watch(storeSellersControllerProvider).isLoading;
    if (widget.compact) {
      if (!canChange) return const SizedBox.shrink();
      return TextButton(
          onPressed: busy || actionBusy ? null : _change,
          style: TextButton.styleFrom(
              minimumSize: const Size(48, 48), textStyle: AppTypography.label),
          child: Text(
              busy
                  ? 'Guardando…'
                  : seller == null
                      ? 'Asignar vendedor'
                      : 'Vendedor asignado',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Vendedor interno', style: AppTypography.title),
      const SizedBox(height: 4),
      Text(
          seller == null
              ? 'Sin vendedor'
              : '${seller!.name}${seller!.deleted ? ' · Eliminado' : ''}',
          style: AppTypography.body),
      if (canChange)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: busy || actionBusy ? null : _change,
                style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    textStyle: AppTypography.label),
                child: Text(busy ? 'Guardando…' : 'Cambiar vendedor'))),
    ]);
  }
}

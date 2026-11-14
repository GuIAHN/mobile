import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/store_sellers_providers.dart';

class SellerChoice {
  const SellerChoice(this.seller);
  final StoreSeller? seller;
}

class SellerPickerSheet extends ConsumerWidget {
  const SellerPickerSheet({super.key, this.selectedId});
  final String? selectedId;
  static Future<SellerChoice?> show(BuildContext context,
          {String? selectedId}) =>
      showModalBottomSheet<SellerChoice>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
              ? AnimationStyle.noAnimation
              : null,
          builder: (_) => SellerPickerSheet(selectedId: selectedId));
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellers = ref.watch(storeSellersProvider);
    return SellerSheetFrame(
        title: 'Vendedor de esta operación',
        child: sellers.when(
            loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                    heightFactor: 1,
                    child: CircularProgressIndicator(
                        semanticsLabel: 'Cargando vendedores'))),
            error: (error, _) => SellerLoadError(
                error: error,
                onRetry: () => ref.invalidate(storeSellersProvider)),
            data: (items) => ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    children: [
                      Text(
                          'La asignación se puede cambiar hasta que se realice la compra.',
                          style: AppTypography.bodySm),
                      const SizedBox(height: 12),
                      for (final seller in <StoreSeller?>[
                        null,
                        ...items.where((s) => !s.deleted)
                      ])
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            minVerticalPadding: 12,
                            title: Text(seller?.name ?? 'Sin vendedor',
                                style: AppTypography.body),
                            leading: AppLineIcon(seller?.id == selectedId
                                ? AppIcons.selected
                                : AppIcons.unselected),
                            selected: seller?.id == selectedId,
                            onTap: () =>
                                Navigator.pop(context, SellerChoice(seller))),
                      if (items.isEmpty)
                        Text(
                            'Puedes añadir vendedores desde Perfil → Vendedores.',
                            style: AppTypography.bodySm),
                    ])));
  }
}

class SellerSheetFrame extends StatelessWidget {
  const SellerSheetFrame({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
      child: Material(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
              top: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 8, 8),
                    child: Row(children: [
                      Expanded(child: Text(title, style: AppTypography.h2)),
                      IconButton(
                          tooltip: 'Cerrar',
                          constraints:
                              const BoxConstraints(minHeight: 48, minWidth: 48),
                          onPressed: () => Navigator.pop(context),
                          icon: const AppLineIcon(AppIcons.close)),
                    ])),
                Flexible(fit: FlexFit.loose, child: child),
              ]))));
}

class SellerLoadError extends StatelessWidget {
  const SellerLoadError(
      {super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(sellerError(error), style: AppTypography.body),
        TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                textStyle: AppTypography.label),
            child: const Text('Reintentar')),
      ]));
}

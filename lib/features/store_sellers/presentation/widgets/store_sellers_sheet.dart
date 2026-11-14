import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/store_sellers_providers.dart';
import 'seller_picker_sheet.dart';

class StoreSellersEntry extends ConsumerWidget {
  const StoreSellersEntry({super.key, this.onChanged});
  final VoidCallback? onChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border)),
      child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          leading: const AppLineIcon(AppIcons.account),
          title: Text('Vendedores', style: AppTypography.title),
          subtitle: Text('Gestiona tu equipo y el vendedor de este teléfono.',
              style: AppTypography.bodySm),
          trailing: const AppLineIcon(AppIcons.next),
          onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  backgroundColor: Colors.transparent,
                  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
                      ? AnimationStyle.noAnimation
                      : null,
                  builder: (_) => const StoreSellersSheet()).then((_) {
                if (context.mounted) onChanged?.call();
              })));
}

class StoreSellersSheet extends ConsumerWidget {
  const StoreSellersSheet({super.key});
  Future<void> _select(BuildContext context, WidgetRef ref, String? id) async {
    final success =
        await ref.read(storeSellersControllerProvider.notifier).select(id);
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              sellerError(ref.read(storeSellersControllerProvider).error))));
    }
  }

  Future<void> _remove(
      BuildContext context, WidgetRef ref, StoreSeller seller) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                scrollable: true,
                title: Text('Eliminar vendedor', style: AppTypography.h2),
                content: Text(
                    '¿Eliminar a ${seller.name}? Sus ventas anteriores conservarán su nombre. Ya no podrá asignarse a operaciones nuevas.',
                    style: AppTypography.body),
                actions: [
                  TextButton(
                      style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          textStyle: AppTypography.label),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar')),
                  TextButton(
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.errorInk,
                          minimumSize: const Size(48, 48),
                          textStyle: AppTypography.label),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Eliminar'))
                ]));
    if (confirmed != true || !context.mounted) return;
    final success = await ref
        .read(storeSellersControllerProvider.notifier)
        .remove(seller.id);
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              sellerError(ref.read(storeSellersControllerProvider).error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellers = ref.watch(storeSellersProvider);
    final selection = ref.watch(phoneSellerProvider);
    final busy = ref.watch(storeSellersControllerProvider).isLoading;
    return SellerSheetFrame(
        title: 'Vendedores',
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
                      Text('Vendedor de este teléfono',
                          style: AppTypography.title),
                      const SizedBox(height: 4),
                      Text(
                          'Se usará en las operaciones nuevas. Las anteriores mantienen su asignación.',
                          style: AppTypography.bodySm),
                      if (selection.isLoading) const LinearProgressIndicator(),
                      if (selection.hasError)
                        SellerLoadError(
                            error: selection.error!,
                            onRetry: () => ref.invalidate(phoneSellerProvider)),
                      if (!selection.isLoading && !selection.hasError) ...[
                        if (selection.valueOrNull != null &&
                            !items.any((s) => s.id == selection.valueOrNull))
                          Text(
                              'El vendedor seleccionado ya no está disponible. Elige otro o Sin vendedor.',
                              style: AppTypography.bodySm),
                        const SizedBox(height: 8),
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            minVerticalPadding: 12,
                            leading: AppLineIcon(selection.valueOrNull == null
                                ? AppIcons.selected
                                : AppIcons.unselected),
                            selected: selection.valueOrNull == null,
                            title:
                                Text('Sin vendedor', style: AppTypography.body),
                            enabled: !busy,
                            onTap: () => _select(context, ref, null)),
                        for (final seller in items)
                          ListTile(
                              contentPadding: EdgeInsets.zero,
                              minVerticalPadding: 12,
                              leading: AppLineIcon(
                                  selection.valueOrNull == seller.id
                                      ? AppIcons.selected
                                      : AppIcons.unselected),
                              selected: selection.valueOrNull == seller.id,
                              title:
                                  Text(seller.name, style: AppTypography.body),
                              subtitle: selection.valueOrNull == seller.id
                                  ? Text('Este teléfono',
                                      style: AppTypography.meta)
                                  : null,
                              enabled: !busy,
                              onTap: () => _select(context, ref, seller.id),
                              trailing: PopupMenuButton<String>(
                                  tooltip: 'Opciones de ${seller.name}',
                                  enabled: !busy,
                                  onSelected: (action) {
                                    if (action == 'edit') {
                                      showDialog<void>(
                                          context: context,
                                          builder: (_) =>
                                              SellerNameDialog(seller: seller));
                                    } else {
                                      _remove(context, ref, seller);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                        const PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Renombrar')),
                                        const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Eliminar'))
                                      ])),
                      ],
                      if (items.isEmpty)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                                'Todavía no tienes vendedores. Añade el primero para identificar sus ventas.',
                                style: AppTypography.bodySm)),
                      const SizedBox(height: 12),
                      Text('${items.length}/50 vendedores activos',
                          style: AppTypography.meta),
                      const SizedBox(height: 12),
                      ElevatedButton(
                          onPressed: busy || items.length >= 50
                              ? null
                              : () => showDialog<void>(
                                  context: context,
                                  builder: (_) => const SellerNameDialog()),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.textOnPrimary,
                              minimumSize: const Size(double.infinity, 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 16)),
                          child: Text('AÑADIR VENDEDOR',
                              textAlign: TextAlign.center,
                              style: AppTypography.label.copyWith(
                                  color: busy || items.length >= 50
                                      ? AppColors.disabledText
                                      : AppColors.textOnPrimary))),
                    ])));
  }
}

class SellerNameDialog extends ConsumerStatefulWidget {
  const SellerNameDialog({super.key, this.seller});
  final StoreSeller? seller;
  @override
  ConsumerState<SellerNameDialog> createState() => _SellerNameDialogState();
}

class _SellerNameDialogState extends ConsumerState<SellerNameDialog> {
  late final controller = TextEditingController(text: widget.seller?.name);
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final success = await ref
        .read(storeSellersControllerProvider.notifier)
        .save(controller.text, id: widget.seller?.id);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() =>
          error = sellerError(ref.read(storeSellersControllerProvider).error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(storeSellersControllerProvider).isLoading;
    return PopScope(
        canPop: !busy,
        child: AlertDialog(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            scrollable: true,
            title: Text(
                widget.seller == null
                    ? 'Añadir vendedor'
                    : 'Renombrar vendedor',
                style: AppTypography.h2),
            content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('NOMBRE', style: AppTypography.overline),
                  const SizedBox(height: 8),
                  TextField(
                      controller: controller,
                      enabled: !busy,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.words,
                      style: AppTypography.body,
                      decoration: InputDecoration(
                          hintText: 'Nombre del vendedor',
                          hintStyle: AppTypography.body
                              .copyWith(color: AppColors.textSecondary),
                          counterStyle: AppTypography.meta)),
                  if (error != null)
                    Semantics(
                        liveRegion: true,
                        child: Text(error!,
                            style: AppTypography.bodySm
                                .copyWith(color: AppColors.errorInk))),
                ]),
            actions: [
              TextButton(
                  style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      textStyle: AppTypography.label),
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: const Text('Cancelar')),
              TextButton(
                  style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      textStyle: AppTypography.label),
                  onPressed: busy ? null : _save,
                  child: Text(busy ? 'Guardando…' : 'Guardar')),
            ]));
  }
}

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class OfferUpdatedNotice extends StatelessWidget {
  const OfferUpdatedNotice(
      {super.key,
      this.fields = const [],
      this.loading = false,
      this.failed = false,
      this.onRetry,
      this.actualUpdate = true});
  final List<String> fields;
  final bool loading;
  final bool failed;
  final bool actualUpdate;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    const names = {
      'price': 'precio',
      'delivery': 'delivery',
      'photos': 'fotos',
      'brand': 'marca',
      'message': 'nota'
    };
    final changed = fields
        .map((field) => names[field])
        .whereType<String>()
        .toSet()
        .join(', ');
    return Semantics(
        liveRegion: true,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  !actualUpdate
                      ? 'Datos de la oferta'
                      : changed.isEmpty
                          ? 'La tienda actualizó su oferta.'
                          : 'La tienda actualizó: $changed.',
                  style: AppTypography.label
                      .copyWith(color: AppColors.textPrimary)),
              Text(
                  loading
                      ? 'Actualizando oferta…'
                      : failed
                          ? 'No pudimos actualizar la oferta. Reintenta antes de comprar.'
                          : 'Revisa los datos actuales antes de confirmar la compra.',
                  style: AppTypography.bodySm),
              if (failed && onRetry != null)
                OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: AppColors.textPrimary,
                        textStyle: AppTypography.label),
                    onPressed: onRetry,
                    child: const Text('Actualizar oferta')),
            ])));
  }
}

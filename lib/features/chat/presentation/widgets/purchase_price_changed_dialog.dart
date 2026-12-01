import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/chat_conversation.dart';

/// Refreshes only the offer. Buying always requires a separate confirmation.
class PurchasePriceChangedDialog extends StatefulWidget {
  const PurchasePriceChangedDialog({super.key, required this.reloadOffer});

  final Future<ChatConversation> Function() reloadOffer;

  @override
  State<PurchasePriceChangedDialog> createState() =>
      _PurchasePriceChangedDialogState();
}

class _PurchasePriceChangedDialogState
    extends State<PurchasePriceChangedDialog> {
  late Future<ChatConversation> _offer;

  @override
  void initState() {
    super.initState();
    _offer = Future.microtask(widget.reloadOffer);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ChatConversation>(
        future: _offer,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          final failed = snapshot.hasError ||
              (!loading && snapshot.data?.purchaseTotal == null);
          return AlertDialog(
            backgroundColor: AppColors.surface,
            scrollable: true,
            title: Text('El precio cambió', style: AppTypography.h2),
            content: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('La compra no se realizó.', style: AppTypography.body),
                  const SizedBox(height: 16),
                  if (loading) ...[
                    LinearProgressIndicator(
                        value: MediaQuery.disableAnimationsOf(context)
                            ? 0.5
                            : null,
                        semanticsLabel: 'Actualizando oferta'),
                    const SizedBox(height: 12),
                    Text('Actualizando oferta…', style: AppTypography.bodySm),
                  ] else if (failed)
                    Text(
                        'No pudimos actualizar la oferta. Reintenta para revisar el precio vigente.',
                        style: AppTypography.body
                            .copyWith(color: AppColors.errorInk))
                  else ...[
                    Text(
                        'Total actualizado: ${Formatters.currency(snapshot.data!.purchaseTotal!)}',
                        style: AppTypography.label),
                    const SizedBox(height: 12),
                    Text('Revisa la oferta antes de confirmar de nuevo.',
                        style: AppTypography.body),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    textStyle: AppTypography.label,
                    minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.pop(context),
                child: Text(loading || failed ? 'Cerrar' : 'Revisar oferta'),
              ),
              if (!loading && failed)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      textStyle: AppTypography.label,
                      minimumSize: const Size(48, 48)),
                  onPressed: () => setState(() {
                    _offer = Future.microtask(widget.reloadOffer);
                  }),
                  child: const Text('Reintentar actualización'),
                ),
            ],
          );
        },
      );
}

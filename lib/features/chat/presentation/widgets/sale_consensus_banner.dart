import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/chat_conversation.dart';

class SaleConsensusBanner extends StatelessWidget {
  const SaleConsensusBanner({
    super.key,
    required this.details,
    required this.isStore,
    required this.busy,
    this.submitting = false,
    this.onConfirmReceipt,
    this.onObjectDelivery,
    this.onMarkDelivered,
    this.onRequestCancellation,
    this.onRespond,
    this.onWithdraw,
  });

  final ChatConversation details;
  final bool isStore;
  final bool busy;
  final bool submitting;
  final VoidCallback? onConfirmReceipt;
  final VoidCallback? onObjectDelivery;
  final VoidCallback? onMarkDelivered;
  final VoidCallback? onRequestCancellation;
  final ValueChanged<String>? onRespond;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    if (details.offerStatus != 'BOUGHT') return const SizedBox.shrink();

    final saleCase = details.activeCase;
    final String title;
    String? message;
    String? reason;
    final actions = <Widget>[];

    Widget button(String key, String label, VoidCallback? action,
        {bool primary = false}) {
      final child = Text(label, textAlign: TextAlign.center);
      return primary
          ? ElevatedButton(
              key: Key(key),
              onPressed: busy ? null : action,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnPrimary,
                elevation: 0,
              ),
              child: child,
            )
          : OutlinedButton(
              key: Key(key),
              onPressed: busy ? null : action,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.textPrimary,
              ),
              child: child,
            );
    }

    final requestCancellation = button(
      'consensus-request-cancellation',
      'Solicitar cancelación',
      onRequestCancellation,
    );
    if (saleCase?.isEscalated == true) {
      title = 'En revisión por soporte';
      message = isStore
          ? 'La comisión queda en pausa hasta que soporte resuelva el caso.'
          : 'Soporte de GuIA-HN está revisando tu compra.';
    } else if (saleCase != null) {
      title = 'Solicitud de cancelación';
      final deadline = _formatDeadline(saleCase.responseDeadlineAt);
      reason = [saleCase.reasonLabel, saleCase.reasonNote]
          .whereType<String>()
          .where((part) => part.trim().isNotEmpty)
          .join(' · ');
      if (saleCase.isAwaitingMyResponse(isStore: isStore)) {
        message = isStore
            ? 'El comprador solicitó cancelar esta compra.'
            : 'La tienda indicó que la compra no se concretó.';
        if (deadline != null) message += ' Responde antes del $deadline.';
        actions.addAll([
          button(
              'consensus-accept',
              isStore ? 'Aceptar cancelación' : 'Sí, no compré',
              onRespond == null ? null : () => onRespond!('ACCEPT'),
              primary: true),
          button(
              'consensus-reject',
              isStore ? 'Ya entregué' : 'No, sí recibí el repuesto',
              onRespond == null ? null : () => onRespond!('REJECT')),
        ]);
      } else if (saleCase.canWithdraw(isStore: isStore)) {
        message = deadline == null
            ? 'Esperando respuesta.'
            : 'Esperando respuesta hasta el $deadline.';
        actions
            .add(button('consensus-withdraw', 'Retirar solicitud', onWithdraw));
      }
    } else if (details.storeMarkedDeliveredAt != null) {
      title = 'Entrega marcada';
      final deadline = _formatDeadline(details.consolidationDeadlineAt);
      message = isStore
          ? 'El comprador tiene 48 horas para confirmar u objetar.'
          : 'La tienda indicó que entregó tu repuesto. Tienes 48 horas para responder.';
      if (deadline != null) message += ' Plazo hasta el $deadline.';
      if (!isStore) {
        actions.addAll([
          button('consensus-confirm-receipt', 'Sí, lo recibí', onConfirmReceipt,
              primary: true),
          button('consensus-object', 'No lo recibí', onObjectDelivery),
        ]);
      }
    } else {
      title = 'Entrega por confirmar';
      final deadline = _formatDeadline(details.consolidationDeadlineAt);
      if (deadline != null) {
        message = isStore
            ? 'La venta se consolida el $deadline si nadie solicita cancelarla.'
            : 'La compra se dará por entregada el $deadline si nadie solicita cancelarla.';
      }
      actions.addAll([
        if (isStore)
          button(
              'deliver-offer-button', 'Marcar como entregado', onMarkDelivered,
              primary: true)
        else
          button('consensus-confirm-receipt', 'Ya recibí mi repuesto',
              onConfirmReceipt,
              primary: true),
        requestCancellation,
      ]);
    }

    return Container(
      key: const Key('sale-consensus-banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primaryMuted,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
              header: true, child: Text(title, style: AppTypography.title)),
          if (message != null) Text(message, style: AppTypography.bodySm),
          if (reason != null && reason.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(reason, style: AppTypography.bodySm),
            ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: actions),
          ],
          if (submitting)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.sm),
              child: LinearProgressIndicator(
                  semanticsLabel: 'Actualizando compra'),
            ),
        ],
      ),
    );
  }
}

String? _formatDeadline(DateTime? value) =>
    value == null ? null : Formatters.localDate(value, withTime: true);

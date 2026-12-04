import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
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
      final style = ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 34)),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14, vertical: 5)),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(AppTypography.label),
        foregroundColor: WidgetStatePropertyAll(
            busy ? AppColors.textSecondary : AppColors.textPrimary),
        backgroundColor: WidgetStatePropertyAll(
            primary ? AppColors.primaryMuted : AppColors.surface),
        side: WidgetStatePropertyAll(primary
            ? BorderSide.none
            : const BorderSide(color: AppColors.grey300)),
        elevation: const WidgetStatePropertyAll(0),
      );
      final child = Text(label, textAlign: TextAlign.center);
      return primary
          ? ElevatedButton(
              key: Key(key),
              onPressed: busy ? null : action,
              style: style,
              child: child)
          : OutlinedButton(
              key: Key(key),
              onPressed: busy ? null : action,
              style: style,
              child: child);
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
      title = isStore ? 'Entrega marcada' : '¿Recibiste el repuesto?';
      final deadline = _formatDeadline(details.consolidationDeadlineAt);
      if (isStore) {
        message = 'El comprador tiene 48 horas para responder.';
        if (deadline != null) message += ' Plazo hasta el $deadline.';
      } else {
        message = deadline == null
            ? 'Tienes 48 horas para responder.'
            : 'Responde antes del $deadline.';
      }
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

    return Padding(
      key: const Key('sale-consensus-banner'),
      padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md,
          actions.isEmpty ? AppSpacing.md : AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            AppLineIcon(
                saleCase?.isEscalated == true ? AppIcons.info : AppIcons.time,
                size: AppIconSize.inline,
                color: AppColors.warningInk),
            const SizedBox(width: 6),
            Expanded(
                child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(title, style: AppTypography.title))),
          ]),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(message,
                  style:
                      AppTypography.bodySm.copyWith(color: AppColors.grey700)),
            ),
          if (reason != null && reason.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(reason, style: AppTypography.bodySm),
            ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 2),
            Wrap(spacing: AppSpacing.sm, runSpacing: 0, children: actions),
          ],
          if (submitting)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: LinearProgressIndicator(
                  value: MediaQuery.disableAnimationsOf(context) ? 0.5 : null,
                  semanticsLabel: 'Actualizando compra'),
            ),
        ],
      ),
    );
  }
}

String? _formatDeadline(DateTime? value) =>
    value == null ? null : Formatters.localDate(value, withTime: true);

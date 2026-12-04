import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class CancelPurchaseResult {
  const CancelPurchaseResult({this.reason});

  final String? reason;
}

class CancelPurchaseDialog extends StatefulWidget {
  const CancelPurchaseDialog({super.key, this.deliveryObjection = false});

  final bool deliveryObjection;

  static Future<CancelPurchaseResult?> show(
    BuildContext context, {
    bool deliveryObjection = false,
  }) =>
      showModalBottomSheet<CancelPurchaseResult>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (_) =>
            CancelPurchaseDialog(deliveryObjection: deliveryObjection),
      );

  @override
  State<CancelPurchaseDialog> createState() => _CancelPurchaseDialogState();
}

class _CancelPurchaseDialogState extends State<CancelPurchaseDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final objection = widget.deliveryObjection;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(AppSpacing.xl2, 0, AppSpacing.xl2,
            AppSpacing.xl2 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
                objection
                    ? 'Reportar que no lo recibiste'
                    : 'Solicitar cancelación',
                style: AppTypography.h2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              objection
                  ? 'Soporte de GuIA-HN revisará qué pasó con la entrega.'
                  : 'La tienda tendrá 48 horas para responder. Si ya entregó el repuesto y rechaza la solicitud, soporte revisará la compra.',
              style: AppTypography.body,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Motivo (opcional)', style: AppTypography.label),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _reasonController,
              maxLength: objection ? 500 : 280,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: objection
                    ? 'Cuéntanos qué pasó'
                    : 'Ej. Ya no necesito el repuesto',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ElevatedButton(
              key: const Key('submit-purchase-request'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnPrimary,
              ),
              onPressed: () {
                final value = _reasonController.text.trim();
                Navigator.pop(context,
                    CancelPurchaseResult(reason: value.isEmpty ? null : value));
              },
              child: Text(
                  objection
                      ? 'Enviar reporte'
                      : 'Enviar solicitud de cancelación',
                  textAlign: TextAlign.center),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.textPrimary,
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Volver'),
            ),
          ],
        ),
      ),
    );
  }
}

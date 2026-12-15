import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/di/ally_benefits_dependencies.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_icons.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../shared/widgets/terms_document_content.dart';
import '../../../domain/entities/ally_benefits.dart';
import '../../providers/ally_benefits_provider.dart';

class AllyInvitationCard extends StatelessWidget {
  const AllyInvitationCard({super.key, required this.invitation});
  final AllyInvitation invitation;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Te invitamos a Aliados GUIA', style: AppTypography.h2),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Al aceptar, empezarás a acumular el 3 % de tus compras elegibles entregadas en GuIA.',
            style: AppTypography.body,
          ),
          const SizedBox(height: AppSpacing.lg),
          _AllyButton(
            label: 'Ver términos y unirme',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                  builder: (_) => _AllyTermsPage(invitation: invitation)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllyTermsPage extends ConsumerStatefulWidget {
  const _AllyTermsPage({required this.invitation});
  final AllyInvitation invitation;

  @override
  ConsumerState<_AllyTermsPage> createState() => _AllyTermsPageState();
}

class _AllyTermsPageState extends ConsumerState<_AllyTermsPage> {
  bool _saving = false;

  Future<void> _accept() async {
    if (_saving) return;
    setState(() => _saving = true);
    var message =
        'Ya eres Aliado GUIA. Consulta tu devolución en Estadísticas.';
    try {
      await ref.read(acceptAllyInvitationProvider)(widget.invitation);
    } on Exception {
      message =
          'No pudimos confirmar tu aceptación. Revisa el estado de la invitación en Inicio.';
    }
    if (!mounted) return;
    // The dashboard card may have been rebuilt while the document was open.
    ref.invalidate(allyBenefitsProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Row(children: [
                IconButton(
                  tooltip: 'Volver',
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(AppIcons.back),
                ),
                Expanded(child: Text('Aliados GUIA', style: AppTypography.h2)),
              ]),
              Text('Versión ${widget.invitation.termsVersion}',
                  style: AppTypography.meta),
              Expanded(
                  child: TermsDocumentContent(content: widget.invitation.text)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl2),
                child: _AllyButton(
                  label: 'Aceptar y unirme',
                  loading: _saving,
                  onPressed: _accept,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Ahora no'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllyButton extends StatelessWidget {
  const _AllyButton(
      {required this.label, required this.onPressed, this.loading = false});
  final String label;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        shape: const StadiumBorder(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        minimumSize: const Size(double.infinity, 48),
        padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.lg, horizontal: AppSpacing.md),
        textStyle: AppTypography.h2,
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                  color: AppColors.textOnPrimary,
                  strokeWidth: 2,
                  semanticsLabel: 'Confirmando aceptación'))
          : Text(label, textAlign: TextAlign.center),
    );
  }
}

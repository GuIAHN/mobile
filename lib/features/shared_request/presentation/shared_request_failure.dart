import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../domain/shared_request.dart';

class SharedRequestFailure extends StatelessWidget {
  const SharedRequestFailure(
      {required this.problem, required this.retry, super.key});
  final Object? problem;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final message = switch (problem) {
      SharedRequestProblem.unavailable =>
        'Este enlace ya no está disponible. Pide un enlace nuevo a quien lo compartió.',
      SharedRequestProblem.busy =>
        'Hay demasiadas consultas. Espera un momento e inténtalo de nuevo.',
      SharedRequestProblem.connection =>
        'No se pudo conectar con GuIA. Comprueba tu conexión e inténtalo de nuevo.',
      _ => 'No se pudo cargar la solicitud en este momento.',
    };
    return Center(
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AppLineIcon(problem == SharedRequestProblem.unavailable
                  ? AppIcons.link
                  : AppIcons.cloudError),
              const SizedBox(height: 12),
              Text(message,
                  style: AppTypography.body, textAlign: TextAlign.center),
              if (problem != SharedRequestProblem.unavailable)
                TextButton(
                    onPressed: retry,
                    child: Text('Reintentar',
                        style: AppTypography.title
                            .copyWith(color: AppColors.textPrimary))),
            ])));
  }
}

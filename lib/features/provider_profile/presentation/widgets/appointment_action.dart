import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/session_dependencies.dart';
import '../../../../core/domain/entities/user.dart';
import '../../../../core/session/auth_state.dart';
import '../../../../core/session/session_generation_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/appointment_contact.dart';
import '../../domain/usecases/get_appointment_contact_usecase.dart';
import '../providers/provider_profile_providers.dart';

// Only use the respondent link. Do not log, copy or persist the filled URL.
Uri _appointmentForm(AppointmentContact contact) => Uri.https(
      'docs.google.com',
      '/forms/d/e/1FAIpQLSfesZMKoifVNK0pdNryrX4ykc45T8RUHuoQ5Csf8-WAK7FjUw/viewform',
      {
        'usp': 'pp_url',
        if (contact.name.isNotEmpty) 'entry.1000976099': contact.name,
        if (contact.email.isNotEmpty) 'entry.173553093': contact.email,
        if (contact.document != null) 'entry.525113615': contact.document!,
        if (contact.phone != null) 'entry.1966455391': contact.phone!,
      },
    );

class AppointmentAction extends ConsumerStatefulWidget {
  const AppointmentAction({super.key, required this.user});

  final User user;

  @override
  ConsumerState<AppointmentAction> createState() => _AppointmentActionState();
}

class _AppointmentActionState extends ConsumerState<AppointmentAction> {
  bool _busy = false;
  String? _error;

  Future<void> _open() async {
    if (_busy) return;
    final user = widget.user;
    final session = ref.read(sessionGenerationProvider);
    final revision = ref.read(sessionStateProvider).profileRevision;

    bool stillActive() {
      if (!mounted || ref.read(sessionGenerationProvider) != session) {
        return false;
      }
      final state = ref.read(sessionStateProvider);
      final active = state.user;
      return state.isAuthenticated &&
          state.profileTransition == ProfileTransition.idle &&
          state.profileRevision == revision &&
          active != null &&
          active.id == user.id &&
          active.role == user.role &&
          GetAppointmentContactUseCase.isEligible(active);
    }

    if (!stillActive()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref.read(getAppointmentContactUseCaseProvider)(user);
      if (!mounted ||
          !stillActive() ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      final contact = result.toOption().toNullable();
      if (contact == null) {
        _error = 'No pudimos cargar tus datos. Toca para reintentar.';
        return;
      }

      final confirmed = await _confirm(contact);
      if (confirmed != true || !stillActive()) return;
      final opened = await launchUrl(
        _appointmentForm(contact),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) _error = _launchError;
    } catch (_) {
      _error = _launchError;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static const _launchError =
      'No pudimos abrir Google Forms. Toca para reintentar.';

  Future<bool?> _confirm(AppointmentContact contact) {
    final workshop = widget.user.role.isWorkshop;
    final document = workshop ? 'el RIF' : 'la cédula';
    final fields = [
      if (contact.name.isNotEmpty) workshop ? 'la razón social' : 'el nombre',
      if (contact.document != null) document,
      if (contact.email.isNotEmpty) 'el correo',
      if (contact.phone != null) 'el teléfono',
    ];
    final missing = [
      if (contact.document == null) document,
      if (contact.phone == null) 'el teléfono',
    ];
    final details = fields.length < 2
        ? fields.join()
        : '${fields.take(fields.length - 1).join(', ')} y ${fields.last}';
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surface,
        title: Text('Cita para Aliados GuIA', style: AppTypography.h2),
        content: Text(
          [
            if (fields.isNotEmpty)
              'El enlace a Google Forms incluirá $details de tu perfil y puede quedar en el historial del navegador.',
            if (missing.isNotEmpty)
              'Completa ${missing.join(' y ')} en el formulario.',
            'Elige una de las fechas disponibles y revisa tus datos antes de enviar la solicitud.',
          ].join('\n\n'),
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar', style: AppTypography.body),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Abrir formulario',
                style:
                    AppTypography.title.copyWith(color: AppColors.celesteInk)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.border),
    );
    return Material(
      color: AppColors.surface,
      shape: shape,
      child: ListTile(
        key: const Key('profile-appointment'),
        shape: shape,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading:
            const AppLineIcon(AppIcons.period, color: AppColors.celesteInk),
        title: Text('Quiero agendar una cita para Aliados GuIA',
            style: AppTypography.title),
        subtitle: Semantics(
          liveRegion: true,
          child: Text(
            _error ??
                (_busy
                    ? 'Preparando formulario…'
                    : 'Elige una fecha en Google Forms.'),
            style: AppTypography.bodySm.copyWith(
              color: _error == null ? AppColors.grey700 : AppColors.errorInk,
            ),
          ),
        ),
        trailing: const AppLineIcon(AppIcons.externalLink,
            size: AppIconSize.inline, color: AppColors.textSecondary),
        onTap: _busy ? null : _open,
      ),
    );
  }
}

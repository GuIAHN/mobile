import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/business_profile_pictogram.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/auth_provider.dart';
import '../providers/profiles_providers.dart';
import 'profile_label.dart';

class ProfileSelectorDialog extends ConsumerWidget {
  const ProfileSelectorDialog({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        titleTextStyle: AppTypography.h1,
        contentTextStyle: AppTypography.body,
        titlePadding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        title: Row(children: [
          Expanded(child: Text('Cambiar perfil', style: AppTypography.h2)),
          IconButton(
              tooltip: 'Cerrar perfiles',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => Navigator.pop(context),
              icon: const AppLineIcon(AppIcons.close)),
        ]),
        content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
                child: ref.watch(selectableProfilesProvider).when(
                      loading: () => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                              child: CircularProgressIndicator(
                                  semanticsLabel: 'Cargando perfiles'))),
                      error: (_, __) =>
                          Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('No pudimos consultar tus perfiles.'),
                        const SizedBox(height: 12),
                        OutlinedButton(
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                textStyle: AppTypography.title),
                            onPressed: () =>
                                ref.invalidate(selectableProfilesProvider),
                            child: const Text('Reintentar'))
                      ]),
                      data: (profiles) => profiles.hasBoth
                          ? IntrinsicHeight(
                              child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                  for (final role in [
                                    UserRole.store,
                                    UserRole.workshop
                                  ]) ...[
                                    if (role.isWorkshop)
                                      const SizedBox(width: 12),
                                    Expanded(
                                        child: _ProfileChoice(
                                            role: role,
                                            workshopVerified:
                                                profiles.workshopVerified,
                                            active: ref
                                                    .watch(authProvider)
                                                    .user
                                                    ?.role ==
                                                role,
                                            onSelected: () =>
                                                Navigator.pop(context, role))),
                                  ],
                                ]))
                          : const Text(
                              'Tu cuenta no tiene dos perfiles disponibles.'),
                    ))),
      );
}

class _ProfileChoice extends StatelessWidget {
  const _ProfileChoice(
      {required this.role,
      required this.active,
      required this.workshopVerified,
      required this.onSelected});
  final UserRole role;
  final bool active;
  final bool workshopVerified;
  final VoidCallback onSelected;
  @override
  Widget build(BuildContext context) => Semantics(
      selected: active,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            side: BorderSide(
                color: active ? AppColors.profileBadge : AppColors.border,
                width: active ? 1.5 : 1)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('select-profile-${role.name}'),
          onTap: active ? null : onSelected,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 80),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Builder(builder: (context) {
                final picture = BusinessProfilePictogram(
                    picture: role.isStore
                        ? BusinessProfilePicture.store
                        : BusinessProfilePicture.workshop);
                final label = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profileLabel(role), style: AppTypography.title),
                      if (active || role.isWorkshop) ...[
                        const SizedBox(height: 4),
                        Wrap(spacing: 6, runSpacing: 2, children: [
                          if (active)
                            Text('Activo',
                                style: AppTypography.meta
                                    .copyWith(color: AppColors.profileBadge)),
                          if (role.isWorkshop)
                            Text(
                                workshopVerified
                                    ? 'Verificado'
                                    : 'Sin verificar',
                                style: AppTypography.meta),
                        ]),
                      ],
                    ]);
                // Preserve full names at large system text sizes, keeping
                // the two choices side by side and allowing their height to grow.
                final textScale =
                    MediaQuery.textScalerOf(context).scale(16) / 16;
                if (textScale > 1.2) {
                  return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [picture, const SizedBox(height: 8), label]);
                }
                return Row(children: [
                  picture,
                  const SizedBox(width: 8),
                  Expanded(child: label),
                ]);
              }),
            ),
          ),
        ),
      ));
}

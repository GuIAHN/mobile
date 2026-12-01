import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/domain/enums/account_status.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/profiles_providers.dart';
export '../providers/profiles_providers.dart'
    show accountProfilesSummaryProvider;
import '../providers/auth_provider.dart';
import 'profile_switcher.dart';
import 'second_profile_sheet.dart';

class AccountProfilesCard extends ConsumerWidget {
  const AccountProfilesCard({super.key});
  Future<void> _create(
      BuildContext context, WidgetRef ref, UserRole target) async {
    final auth = ref.read(authProvider.notifier);
    final userId = ref.read(authProvider).user!.id;
    final switchNow = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (_) => SecondProfileSheet(target: target, userId: userId));
    if (switchNow == true) {
      final error = await auth.switchProfile(target);
      if (error != null && context.mounted) {
        context.showSnackBar(error, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    if (user == null ||
        user.accountStatus != AccountStatus.active ||
        (!user.role.isStore && !user.role.isWorkshop)) {
      return const SizedBox.shrink();
    }
    final profiles = ref.watch(accountProfilesSummaryProvider);
    final style = OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
        foregroundColor: AppColors.textPrimary,
        textStyle: AppTypography.title);
    return profiles.when(
      loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: Center(
              child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando perfiles'))),
      error: (_, __) => Column(children: [
        Text('No pudimos consultar tus perfiles.', style: AppTypography.bodySm),
        OutlinedButton(
            style: style,
            onPressed: () => ref.invalidate(accountProfilesSummaryProvider),
            child: const Text('Reintentar perfiles'))
      ]),
      data: (summary) {
        if (summary.hasBoth) {
          return OutlinedButton(
              style: style,
              onPressed: () =>
                  ref.read(profileSwitchControllerProvider).showSelector(),
              child: Text('Cambiar perfil · ${profileLabel(user.role)}'));
        }
        final target = summary.storeId != null
            ? UserRole.workshop
            : summary.workshopId != null
                ? UserRole.store
                : null;
        if (target == null) {
          return Text('No hay perfiles de negocio disponibles.',
              style: AppTypography.bodySm);
        }
        final label = target.isWorkshop ? 'taller' : 'tienda';
        return Container(
            key: const Key('account-profiles-card'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Añade un $label a tu cuenta',
                      style: AppTypography.title),
                  const SizedBox(height: 8),
                  Text(
                      'Comparte tus datos de cuenta y cambia de perfil cuando lo necesites.',
                      style: AppTypography.bodySm),
                  const SizedBox(height: 12),
                  OutlinedButton(
                      key: const Key('create-second-profile'),
                      style: style,
                      onPressed: () => _create(context, ref, target),
                      child: Text('Crear $label')),
                ]));
      },
    );
  }
}

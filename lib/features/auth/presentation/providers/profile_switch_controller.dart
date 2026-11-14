import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'auth_provider.dart';
import '../../../../core/session/auth_state.dart';
import 'profiles_providers.dart';
import '../widgets/profile_action_styles.dart';
import '../widgets/profile_label.dart';
import '../widgets/profile_selector_dialog.dart';

/// Coordinates explicit profile changes from Perfil and notification prompts.
final profileSwitchControllerProvider =
    Provider<ProfileSwitchController>((ref) => ProfileSwitchController(ref));

class ProfileSwitchController {
  ProfileSwitchController(this.ref);
  final Ref ref;
  bool _presenting = false;

  BuildContext? get _context =>
      ref.read(appRouterProvider).routerDelegate.navigatorKey.currentContext;

  Future<bool> confirm(UserRole target, {bool openNotification = false}) async {
    final auth = ref.read(authProvider);
    if (auth.user?.role == target) return true;
    if (_presenting ||
        auth.profileTransition != ProfileTransition.idle ||
        auth.user?.profiles?.has(target) != true) {
      return false;
    }
    final context = _context;
    if (context == null) return false;
    _presenting = true;
    bool accepted;
    try {
      accepted = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                    backgroundColor: AppColors.surface,
                    surfaceTintColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 24),
                    titleTextStyle: AppTypography.h1,
                    contentTextStyle: AppTypography.body,
                    title:
                        Text('Cambiar a ${profileLabel(target).toLowerCase()}'),
                    content: const Text(
                        'Volverás al inicio del otro perfil. Los mensajes, formularios y cambios que no hayas enviado se descartarán.'),
                    actions: [
                      TextButton(
                          style: profileTextActionStyle,
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar')),
                      ElevatedButton(
                          style: profilePrimaryActionStyle,
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(openNotification
                              ? 'Cambiar y abrir'
                              : 'Cambiar perfil')),
                    ],
                  )) ??
          false;
    } finally {
      _presenting = false;
    }
    if (!accepted ||
        ref.read(authProvider).user?.id != auth.user?.id ||
        ref.read(authProvider).profileRevision != auth.profileRevision) {
      return false;
    }
    final error = await ref.read(authProvider.notifier).switchProfile(target);
    if (error != null) {
      final current = _context;
      if (current != null &&
          current.mounted &&
          ref.read(authProvider).profileTransition == ProfileTransition.idle) {
        ScaffoldMessenger.maybeOf(current)
            ?.showSnackBar(SnackBar(content: Text(error)));
      }
    }
    return error == null && ref.read(authProvider).user?.role == target;
  }

  Future<void> showSelector() async {
    if (_presenting ||
        ref.read(authProvider).profileTransition != ProfileTransition.idle) {
      return;
    }
    final context = _context;
    if (context == null) return;
    _presenting = true;
    ref.invalidate(selectableProfilesProvider);
    UserRole? selected;
    try {
      selected = await showDialog<UserRole>(
          context: context, builder: (_) => const ProfileSelectorDialog());
    } finally {
      _presenting = false;
    }
    if (selected != null) await confirm(selected);
  }
}

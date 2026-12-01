export 'profile_selector_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../../../../core/session/auth_state.dart';
import 'profile_action_styles.dart';
export '../providers/profile_switch_controller.dart';
export 'profile_label.dart';

/// Hides private pages during ambiguous transitions and offers recovery.
class ProfileTransitionView extends ConsumerWidget {
  const ProfileTransitionView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final failed = auth.profileTransition == ProfileTransition.failed;
    return Material(
        color: AppColors.background,
        child: SafeArea(
            child: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (!failed)
                    const CircularProgressIndicator(
                        semanticsLabel: 'Sincronizando perfil'),
                  const SizedBox(height: 24),
                  Text(
                      failed
                          ? 'No pudimos sincronizar el perfil'
                          : 'Sincronizando tu perfil…',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Text(
                      failed
                          ? (auth.profileError ??
                              'Revisa tu conexión y reintenta.')
                          : 'Estamos cargando los datos del perfil activo.',
                      textAlign: TextAlign.center),
                  if (failed) ...[
                    const SizedBox(height: 24),
                    ElevatedButton(
                        style: profilePrimaryActionStyle,
                        onPressed: () => ref
                            .read(authProvider.notifier)
                            .synchronizeActiveProfile(),
                        child: const Text('Reintentar',
                            semanticsLabel: 'Reintentar sincronización')),
                    TextButton(
                        style: profileTextActionStyle,
                        onPressed: () =>
                            ref.read(authProvider.notifier).logout(),
                        child: const Text('Cerrar sesión')),
                  ],
                ]),
              )),
        )));
  }
}

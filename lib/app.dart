import 'core/composition/app_data_refresh_integration.dart';
import 'core/composition/store_sellers_integration.dart';
import 'core/composition/profile_setup_integration.dart';
import 'features/chat/presentation/providers/chat_providers.dart';
import 'features/auth/presentation/widgets/profile_switcher.dart';
import 'core/session/profile_transport_gate.dart';
import 'core/session/profile_data_scope.dart';
import 'core/session/session_generation_provider.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/theme_provider.dart';
import 'core/router/app_router.dart';
import 'core/router/route_names.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/app_notification_host.dart';
import 'shared/widgets/maintenance_page.dart';
import 'shared/widgets/app_update_gate.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'core/session/auth_state.dart';
import 'core/services/socket_service.dart';
import 'core/composition/session_state_coordinator.dart';
import 'core/notifications/foreground_notification_toast_provider.dart';
import 'core/notifications/notification_model.dart';
import 'core/notifications/notification_route_resolver.dart';
import 'core/composition/profile_notification_navigation.dart';
import 'core/domain/enums/user_role.dart';
import 'core/notifications/push_notifications_service.dart';

class GuiAutomotrizApp extends ConsumerStatefulWidget {
  const GuiAutomotrizApp({super.key});

  @override
  ConsumerState<GuiAutomotrizApp> createState() => _GuiAutomotrizAppState();
}

class _GuiAutomotrizAppState extends ConsumerState<GuiAutomotrizApp>
    with WidgetsBindingObserver {
  StreamSubscription<void>? _authenticationRecoverySub;
  StreamSubscription<NotificationTap>? _notificationTapSub;
  StreamSubscription<NotificationTap>? _foregroundPushSub;
  bool _recoveringRealtime = false;
  NotificationTap? _pendingNotificationTap;
  String? _lastNotificationTapKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authenticationRecoverySub = ref
        .read(socketServiceProvider)
        .onAuthenticationRequired
        .listen((_) => unawaited(_recoverRealtimeSession(verifySession: true)));
    _notificationTapSub = PushNotificationsService.onNotificationTap
        .listen(_queueNotificationTap);
    _foregroundPushSub =
        PushNotificationsService.onForegroundNotification.listen((tap) {
      if (!mounted ||
          ref.read(authProvider).status != AuthStatus.authenticated ||
          ref.read(socketServiceProvider).isConnected) {
        return;
      }
      ref.read(refreshOfferNotificationProvider)(tap.type);
    });
    final initialTap = PushNotificationsService.takeInitialNotificationTap();
    if (initialTap != null) _pendingNotificationTap = initialTap;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushPendingNotificationTap();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_recoverRealtimeSession());
    }
  }

  Future<void> _recoverRealtimeSession({bool verifySession = false}) async {
    if (_recoveringRealtime ||
        ref.read(authProvider).status != AuthStatus.authenticated) {
      return;
    }

    _recoveringRealtime = true;
    try {
      // A server-requested authentication recovery verifies the session and
      // lets AuthInterceptor rotate an expired JWT. A normal app resume only
      // asks the socket to reconnect when needed; it must not refetch the full
      // profile or tear down a healthy transport on every foreground event.
      if (verifySession || ref.read(authProvider).user?.profiles != null) {
        await ref.read(authProvider.notifier).refreshUser();
        if (!mounted ||
            ref.read(authProvider).status != AuthStatus.authenticated) {
          return;
        }
      }
      if (ref.read(profileTransportGateProvider).blocked) return;
      await ref.read(socketServiceProvider).connect();
    } catch (error) {
      debugPrint('[Realtime] No se pudo recuperar la conexión: $error');
    } finally {
      _recoveringRealtime = false;
    }
  }

  void _queueNotificationTap(NotificationTap tap) {
    _pendingNotificationTap = tap;
    _flushPendingNotificationTap();
  }

  void _flushPendingNotificationTap() {
    if (!mounted ||
        ref.read(authProvider).status != AuthStatus.authenticated ||
        _pendingNotificationTap == null) {
      return;
    }

    final tap = _pendingNotificationTap!;
    ref.read(refreshOfferNotificationProvider)(tap.type);
    final destination = NotificationRouteResolver.resolve(
      type: tap.type,
      data: tap.data,
    );
    _pendingNotificationTap = null;
    final dedupeId = tap.notificationId ??
        tap.data['messageId']?.toString() ??
        tap.data['message_id']?.toString();
    if (dedupeId != null) {
      final tapKey = '$dedupeId|$destination';
      if (_lastNotificationTapKey == tapKey) return;
      _lastNotificationTapKey = tapKey;
    }

    unawaited(ref.read(profileNotificationNavigationProvider).open(
        destination: destination,
        target: NotificationRouteResolver.requiredProfile(
            type: tap.type, data: tap.data),
        notificationId: tap.notificationId,
        type: tap.type));
  }

  void _openInAppNotification(NotificationModel notification) {
    final destination = notification.destinationPath;
    if (destination == null) return;
    unawaited(ref.read(profileNotificationNavigationProvider).open(
        destination: destination,
        target: notification.targetProfile == null
            ? null
            : UserRole.fromString(notification.targetProfile),
        notificationId: notification.sourceId));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authenticationRecoverySub?.cancel();
    _notificationTapSub?.cancel();
    _foregroundPushSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ⚠️ Línea temporal para forzar reset al Onboarding. Coméntala tras reiniciar.

    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    // Mantiene viva la escucha de notificaciones en tiempo real (toast
    // interno cuando la app está en foreground)
    ref.watch(foregroundNotificationToastProvider);

    ref.listen<AuthStatus>(
      authProvider.select((s) => s.status),
      (previous, next) {
        if (next == AuthStatus.authenticated) {
          _flushPendingNotificationTap();
        } else if (next == AuthStatus.unauthenticated) {
          _discardPendingNotificationNavigation();
        }
      },
    );

    ref.listen<String?>(
      authProvider.select((state) => state.user?.id),
      (previous, next) {
        if (previous == next) return;
        // Conservar el tap que abrió la app mientras se hidrata por primera
        // vez la misma sesión. Un logout (A -> null) o un cambio directo
        // (A -> B) sí debe descartar cualquier destino privado anterior.
        if (previous != null || next == null) {
          _discardPendingNotificationNavigation();
        }
      },
    );

    // Mantiene activa la frontera que reinicia cachés y transportes cuando
    // cambia la identidad dentro del mismo ProviderScope.
    ref.watch(sessionStateCoordinatorProvider);

    return MaterialApp.router(
      title: 'GuIA Automotriz HN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final authState = ref.watch(authProvider);
        final blocked = ref.watch(
            profileTransportGateProvider.select((state) => state.blocked));
        final accountGeneration = ref.watch(sessionGenerationProvider);
        final scopeKey =
            '${authState.user?.id}:${authState.user?.role.value}:${authState.profileRevision}:$accountGeneration';
        return AppUpdateGate(
          backButtonDispatcher: router.backButtonDispatcher,
          child: AppNotificationHost(
            onNotificationTap: _openInAppNotification,
            child: ListenableBuilder(
              listenable: router.routerDelegate,
              child: ProfileDataScope(
                key: ValueKey(scopeKey),
                generation: accountGeneration + authState.profileRevision,
                transportEpoch: ref.read(profileTransportGateProvider).epoch,
                child: AppDataRefreshIntegration(
                  child: StoreSellersIntegration(
                    child: ProfileSetupIntegration(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
              builder: (context, content) {
                final publicShare = RouteNames.isSharedRequest(
                    router.routerDelegate.currentConfiguration.uri);
                final switching = !publicShare &&
                    (blocked ||
                        authState.profileTransition != ProfileTransition.idle);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Offstage(offstage: switching, child: content),
                    if (switching && authState.isAuthenticated)
                      const ProfileTransitionView(),
                    if (!publicShare &&
                        authState.status == AuthStatus.error &&
                        authState.user == null)
                      MaintenancePage(
                        onRetry: () =>
                            ref.read(authProvider.notifier).checkAuthStatus(),
                        message: authState.errorMessage ??
                            'El sistema está en mantenimiento.',
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _discardPendingNotificationNavigation() {
    _pendingNotificationTap = null;
    _lastNotificationTapKey = null;
    PushNotificationsService.discardPendingNotificationTap();
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/enums/user_role.dart';
import '../router/app_router.dart';
import '../router/route_names.dart';
import '../domain/enums/service_type.dart';
import '../../features/home/presentation/providers/home_providers.dart';
import '../../features/reports/presentation/providers/ally_benefits_provider.dart';
import '../session/profile_transport_gate.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/widgets/profile_switcher.dart';
import '../../features/chat/presentation/providers/chat_providers.dart';
import '../../features/notifications/presentation/providers/notifications_providers.dart';
import '../notifications/notification_route_resolver.dart';
import '../di/notification_dependencies.dart';

final profileNotificationNavigationProvider =
    Provider<ProfileNotificationNavigation>(
        (ref) => ProfileNotificationNavigation(ref));

class ProfileNotificationNavigation {
  ProfileNotificationNavigation(this.ref);
  final Ref ref;
  bool _opening = false;

  Future<bool> open(
      {required String destination,
      UserRole? target,
      String? notificationId,
      String? type}) async {
    if (_opening ||
        !ref.read(authProvider).isAuthenticated ||
        ref.read(profileTransportGateProvider).blocked) {
      return false;
    }
    _opening = true;
    final original = ref.read(authProvider);
    try {
      target ??= NotificationRouteResolver.profileForDestination(destination);
      // Message notifications currently carry no receiver role. Conversation
      // membership is account-based; inspect its offer before choosing a role.
      final uri = Uri.parse(destination);
      if (target == null &&
          original.user?.profiles?.hasBoth == true &&
          uri.pathSegments.length == 2 &&
          uri.pathSegments.first == 'chats') {
        final result = await ref.read(getConversationProfileUseCaseProvider)(
            uri.pathSegments[1], original.user!.id);
        target = result.fold((failure) => throw failure, (profile) => profile);
      }
      if (ref.read(authProvider).user?.id != original.user?.id ||
          ref.read(authProvider).profileRevision != original.profileRevision) {
        return false;
      }
      if (target != null &&
          original.user?.role != target &&
          original.user?.profiles?.hasBoth == true) {
        if (!await ref
            .read(profileSwitchControllerProvider)
            .confirm(target, openNotification: true)) {
          return false;
        }
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!ref.read(authProvider).isAuthenticated ||
          ref.read(profileTransportGateProvider).blocked ||
          ref.read(authProvider).user?.id != original.user?.id) {
        return false;
      }
      if (type != null) ref.read(refreshOfferNotificationProvider)(type);
      final router = ref.read(appRouterProvider);
      if (destination == RouteNames.allyInvitation) {
        // Read the new profile scope after a possible store-to-workshop switch.
        final context = router.routerDelegate.navigatorKey.currentContext;
        if (context == null || !context.mounted) return false;
        final profile = ProviderScope.containerOf(context, listen: false);
        profile.read(homeTabProvider.notifier).state = MainNavigationTab.home;
        profile.read(selectedServiceTypeProvider.notifier).state =
            ServiceType.storeDashboard;
        profile.invalidate(allyBenefitsProvider);
        router.go(RouteNames.home);
      } else if (router.routerDelegate.currentConfiguration.uri.toString() !=
          destination) {
        // Do not await the route lifetime: it may outlive this profile.
        router.push<void>(destination);
      }
      if (notificationId != null) {
        await ref.read(markNotificationReadUseCaseProvider)(notificationId);
        ref.invalidate(unreadNotificationsCountProvider);
        ref.invalidate(notificationsProvider);
      }
      return true;
    } catch (_) {
      final context = ref
          .read(appRouterProvider)
          .routerDelegate
          .navigatorKey
          .currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
            content: Text(
                'No pudimos abrir la notificación. Revisa tu conexión y reintenta.')));
      }
      return false;
    } finally {
      _opening = false;
    }
  }
}

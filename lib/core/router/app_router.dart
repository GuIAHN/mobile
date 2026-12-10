import '../domain/enums/review_target_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../storage/secure_storage.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../session/auth_state.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/register_type_page.dart';
import '../../features/auth/presentation/pages/register_user_page.dart';
import '../../features/auth/presentation/pages/register_workshop_page.dart';
import '../../features/auth/presentation/pages/register_mechanic_page.dart';
import '../../features/auth/presentation/pages/register_store_page.dart';
import '../../features/vehicles/presentation/pages/register_vehicles_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../composition/app_home_shell.dart';
import '../../features/home/presentation/pages/providers_list_page.dart';
import '../domain/enums/service_type.dart';
import '../../features/home/presentation/pages/mechanic_detail_page.dart';
import '../../features/home/presentation/pages/store_detail_page.dart';
import '../../features/chat/presentation/pages/conversations_inbox_page.dart';
import '../../features/chat/presentation/pages/chat_thread_detail_page.dart';
import '../../features/chat/presentation/pages/chat_conversation_page.dart';
import '../../features/purchases/presentation/pages/consumer_purchases_page.dart';
import '../../features/chat/presentation/pages/store_sales_page.dart';
import '../../features/reviews/presentation/pages/provider_reviews_page.dart';
import '../../features/reviews/presentation/widgets/provider_feedback_integration.dart';
import '../../features/reviews/presentation/pages/pending_reviews_page.dart';
import '../../features/reviews/presentation/pages/review_editor_sheet.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import 'route_names.dart';
import '../../features/shared_request/presentation/shared_request_page.dart';
import '../../features/shared_request/presentation/shared_request_history_page.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen<AuthState>(
      authProvider,
      (previous, next) {
        notifyListeners();
      },
    );
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

/// Proveedor global del router de la app.
final appRouterProvider = Provider<GoRouter>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final listenable = ref.watch(routerNotifierProvider);
  final revision =
      ref.watch(authProvider.select((state) => state.profileRevision));
  final config = AppRouter(storage, listenable,
      authStatus: () => ref.read(authProvider).status,
      initialLocation: revision > 0 ? RouteNames.home : RouteNames.splash);
  final router = config.router;
  ref.listen(authProvider.select((s) => s.user?.id), (oldId, newId) {
    if (oldId != null && oldId != newId) {
      final path = router.routerDelegate.currentConfiguration.uri;
      // Completing consumer registration signs out the temporary session
      // before the existing login screen. Preserve its pending invitation.
      if (!(newId == null && path.path == RouteNames.registerVehicles)) {
        config._pendingShare = null;
      }
      if (RouteNames.isSharedRequest(path) ||
          path.path.startsWith(RouteNames.receivedSearches)) {
        router.go(newId == null ? RouteNames.login : RouteNames.home);
      }
    }
  });
  ref.onDispose(router.dispose);
  return router;
});

class AppRouter {
  final SecureStorage _storage;
  final Listenable _listenable;

  String? _pendingShare;
  final AuthStatus Function()? authStatus;
  final String initialLocation;
  AppRouter(this._storage, this._listenable,
      {this.initialLocation = RouteNames.splash, this.authStatus});

  GoRouter get router => GoRouter(
        initialLocation: initialLocation,
        // Shared URLs contain a bearer token. Never log navigation locations.
        debugLogDiagnostics: false,
        refreshListenable: _listenable,
        redirect: _redirect,
        routes: [
          GoRoute(
            path: RouteNames.sharedRequest,
            builder: (context, state) => ReceivedRequestOpeningPage.link(
              state.pathParameters['token']!,
              key: ValueKey(state.pathParameters['token']),
            ),
          ),
          GoRoute(
            path: RouteNames.receivedSearches,
            builder: (_, __) => const SharedRequestHistoryPage(),
            routes: [
              GoRoute(
                  path: ':id',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    if (state.extra == id) {
                      return SharedRequestPage(requestId: id);
                    }
                    return ReceivedRequestOpeningPage.saved(id,
                        key: ValueKey(id));
                  })
            ],
          ),
          // ── Splash / Auth guard ─────────────────────────────────────────
          GoRoute(
            path: RouteNames.splash,
            builder: (context, state) => const _SplashPage(),
          ),

          // ── Onboarding ────────────────────────────────────────────────────
          GoRoute(
            path: RouteNames.onboarding,
            name: 'onboarding',
            builder: (context, state) => const OnboardingPage(),
          ),

          // ── Auth ─────────────────────────────────────────────────────────
          GoRoute(
            path: RouteNames.login,
            name: 'login',
            builder: (context, state) {
              if (_pendingShare == null) return const LoginPage();
              void cancelShare() {
                _pendingShare = null;
                context.go(RouteNames.login);
              }

              return PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop) cancelShare();
                  },
                  child: LoginPage(onCancelShare: cancelShare));
            },
          ),
          GoRoute(
            path: RouteNames.register,
            name: 'register',
            builder: (context, state) => const RegisterTypePage(),
            routes: [
              GoRoute(
                path: 'user',
                name: 'registerUser',
                builder: (context, state) => const RegisterUserPage(),
              ),
              GoRoute(
                path: 'workshop',
                name: 'registerWorkshop',
                builder: (context, state) => const RegisterWorkshopPage(),
              ),
              GoRoute(
                path: 'mechanic',
                name: 'registerMechanic',
                builder: (context, state) => const RegisterMechanicPage(),
              ),
              GoRoute(
                path: 'store',
                name: 'registerStore',
                builder: (context, state) => const RegisterStorePage(),
              ),
              GoRoute(
                path: 'vehicles',
                name: 'registerVehicles',
                builder: (context, state) => const RegisterVehiclesPage(),
              ),
            ],
          ),
          GoRoute(
            path: RouteNames.forgotPassword,
            name: 'forgotPassword',
            builder: (context, state) => const ForgotPasswordPage(),
          ),

          // ── Home ─────────────────────────────────────────────────────────
          GoRoute(
            path: RouteNames.home,
            name: 'home',
            builder: (context, state) => const HomePage(),
          ),
          GoRoute(
            path: RouteNames.notifications,
            name: 'notifications',
            builder: (context, state) => const NotificationsPage(),
          ),
          GoRoute(
            path: RouteNames.workshops,
            name: 'workshops',
            builder: (context, state) =>
                const ProvidersListPage(serviceType: ServiceType.workshops),
          ),
          GoRoute(
            path: RouteNames.mechanics,
            name: 'mechanics',
            builder: (context, state) =>
                const ProvidersListPage(serviceType: ServiceType.mechanic),
          ),
          GoRoute(
            path: RouteNames.mechanicDetail,
            name: 'mechanicDetail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ProviderFeedbackIntegration(
                  child: MechanicDetailPage(
                mechanicId: id,
                distanceKm: (state.extra as num?)?.toDouble(),
              ));
            },
          ),
          GoRoute(
            path: RouteNames.workshopDetail,
            name: 'workshopDetail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ProviderFeedbackIntegration(
                  child: StoreDetailPage(
                storeId: id,
                serviceType: ServiceType.workshops,
                distanceKm: (state.extra as num?)?.toDouble(),
              ));
            },
          ),
          GoRoute(
            path: RouteNames.storeDetail,
            name: 'storeDetail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ProviderFeedbackIntegration(
                  child: StoreDetailPage(
                storeId: id,
                distanceKm: (state.extra as num?)?.toDouble(),
                reviewOfferId: state.uri.queryParameters['reviewOfferId'],
              ));
            },
          ),
          GoRoute(
            path: RouteNames.providerReviews,
            name: 'providerReviews',
            builder: (context, state) {
              final id = state.pathParameters['targetId']!;
              final offerId = state.uri.queryParameters['offerId'];
              return ProviderReviewsPage(
                targetId: id,
                targetProfile: ReviewTargetProfile.parse(
                        state.uri.queryParameters['profile']) ??
                    (offerId != null ||
                            (state.uri.queryParameters['view'] == 'received' &&
                                ProviderScope.containerOf(context,
                                            listen: false)
                                        .read(authProvider)
                                        .user
                                        ?.role
                                        .isStore ==
                                    true)
                        ? ReviewTargetProfile.store
                        : ReviewTargetProfile.mechanic),
                offerId: offerId,
                isOwnProfile: state.uri.queryParameters['view'] == 'received',
              );
            },
          ),
          GoRoute(
            path: RouteNames.pendingReviews,
            name: 'pendingReviews',
            builder: (context, state) => const PendingReviewsPage(),
          ),
          GoRoute(
            path: RouteNames.reviewEditor,
            name: 'reviewEditor',
            pageBuilder: (context, state) {
              final query = state.uri.queryParameters;
              final reduceMotion = MediaQuery.disableAnimationsOf(context);
              return CustomTransitionPage<bool>(
                key: state.pageKey,
                opaque: false,
                barrierDismissible: true,
                barrierColor: Colors.black.withValues(alpha: 0.48),
                transitionDuration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                reverseTransitionDuration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                child: ReviewEditorSheet(
                  targetId: query['targetId'],
                  targetProfile: ReviewTargetProfile.parse(query['profile']),
                  conversationId: query['conversationId'],
                  offerId: query['offerId'],
                  providerName: query['providerName'] ?? 'la tienda',
                  readOnly: query['readOnly'] == 'true',
                ),
                transitionsBuilder: (_, animation, __, child) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                        reverseCurve: Curves.easeInCubic,
                      ),
                    ),
                    child: child,
                  );
                },
              );
            },
          ),

          // ── Vehículos ────────────────────────────────────────────────────
          GoRoute(
            path: RouteNames.vehicles,
            name: 'vehicles',
            builder: (context, state) =>
                const _PlaceholderPage(title: 'Vehículos'),
            routes: [
              GoRoute(
                path: ':id',
                name: 'vehicleDetail',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return _PlaceholderPage(title: 'Vehículo $id');
                },
              ),
            ],
          ),

          // ── Chats ────────────────────────────────────────────────────────
          // Compatibilidad temporal con enlaces antiguos:
          // /chats/:requestId/:conversationId.
          GoRoute(
            path: '/chats/:legacyRequestId/:legacyConversationId',
            builder: (context, state) {
              final conversationId =
                  state.pathParameters['legacyConversationId']!;
              return ChatConversationPage(conversationId: conversationId);
            },
          ),
          GoRoute(
            path: RouteNames.chatInbox,
            name: 'chatInbox',
            builder: (context, state) => const ConversationsInboxPage(),
            routes: [
              GoRoute(
                path: ':conversationId',
                name: 'chatConversation',
                builder: (context, state) {
                  final conversationId =
                      state.pathParameters['conversationId']!;
                  return ChatConversationPage(
                    conversationId: conversationId,
                    reviewOfferUpdate:
                        state.uri.queryParameters.containsKey('offerUpdated'),
                    updatedFields: (state.uri.queryParameters['changed'] ?? '')
                        .split(',')
                        .where((s) => s.isNotEmpty)
                        .toList(),
                  );
                },
              ),
            ],
          ),

          // ── Operación comercial ──────────────────────────────────────────
          GoRoute(
            path: RouteNames.purchases,
            name: 'purchases',
            builder: (context, state) => const ConsumerPurchasesPage(),
            routes: [
              GoRoute(
                path: ':requestId',
                name: 'purchaseDetail',
                builder: (context, state) {
                  final requestId = state.pathParameters['requestId']!;
                  return ChatThreadDetailPage(
                      threadId: requestId,
                      updatedOfferId: state.uri.queryParameters['offerUpdated'],
                      updatedFields:
                          (state.uri.queryParameters['changed'] ?? '')
                              .split(',')
                              .where((s) => s.isNotEmpty)
                              .toList());
                },
              ),
            ],
          ),
          GoRoute(
            path: RouteNames.sales,
            name: 'sales',
            builder: (context, state) => const StoreSalesPage(),
            routes: [
              GoRoute(
                path: ':requestId',
                name: 'saleDetail',
                builder: (context, state) {
                  final requestId = state.pathParameters['requestId']!;
                  return ChatThreadDetailPage(threadId: requestId);
                },
              ),
            ],
          ),
        ],
      );

  /// Guard global: redirige según estado de auth y onboarding.
  Future<String?> _redirect(BuildContext context, GoRouterState state) async {
    final isLink = state.fullPath == RouteNames.sharedRequest;
    if (isLink && !RouteNames.isSharedRequest(state.uri)) {
      return RouteNames.splash;
    }
    final hasToken = await _storage.hasToken();
    final status = authStatus?.call();
    final signedIn =
        hasToken && (status == null || status == AuthStatus.authenticated);
    if (isLink) {
      if (signedIn) {
        _pendingShare = null;
        return null;
      }
      _pendingShare = state.uri.path;
      return hasToken ? RouteNames.splash : '${RouteNames.login}?share=1';
    }
    if (_pendingShare != null) {
      final path = state.matchedLocation;
      // The registration screens finish their own setup before returning to login.
      if ([RouteNames.login, RouteNames.home, RouteNames.splash]
          .contains(path)) {
        if (signedIn) return _pendingShare;
        if (hasToken && path == RouteNames.splash) return null;
        if (path != RouteNames.login ||
            state.uri.queryParameters['share'] != '1') {
          return '${RouteNames.login}?share=1';
        }
        return null;
      }
    }
    final seenOnboarding = await _storage.hasSeenOnboarding();

    final isAuthRoute = state.matchedLocation == RouteNames.login ||
        state.matchedLocation == RouteNames.register ||
        state.matchedLocation == RouteNames.registerUser ||
        state.matchedLocation == RouteNames.registerWorkshop ||
        state.matchedLocation == RouteNames.registerMechanic ||
        state.matchedLocation == RouteNames.registerStore ||
        state.matchedLocation == RouteNames.registerVehicles ||
        state.matchedLocation == RouteNames.forgotPassword ||
        state.matchedLocation == RouteNames.splash ||
        state.matchedLocation == RouteNames.onboarding;

    // Si no tiene token y no está en una ruta pública/auth → login
    if (!hasToken && !isAuthRoute) {
      return RouteNames.login;
    }

    // Registration pages own their completion navigation. Redirecting them as
    // soon as a token appeared skipped the success step (and also skipped the
    // consumer vehicle setup). Only entry-level auth pages auto-redirect.
    final shouldLeaveEntryAuth = state.matchedLocation == RouteNames.login ||
        state.matchedLocation == RouteNames.register ||
        state.matchedLocation == RouteNames.forgotPassword ||
        state.matchedLocation == RouteNames.onboarding;
    if (hasToken && shouldLeaveEntryAuth) {
      return RouteNames.home;
    }

    // Rutas iniciales desde Splash
    if (state.matchedLocation == RouteNames.splash) {
      if (hasToken) {
        return RouteNames.home;
      } else {
        return seenOnboarding ? RouteNames.login : RouteNames.onboarding;
      }
    }

    return null;
  }
}

// ── Páginas temporales (reemplazar por las de cada feature) ──────────────────

class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Página placeholder usada hasta que se implementen las features reales.
class _PlaceholderPage extends StatelessWidget {
  final String title;
  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}

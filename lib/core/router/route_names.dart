import '../domain/enums/review_target_profile.dart';

/// Nombres de ruta centralizados.
/// Úsalos siempre en vez de strings literales al navegar.
abstract class RouteNames {
  RouteNames._();

  static const receivedSearches = '/shared-requests';
  static String receivedDetail(String id) => '$receivedSearches/$id';
  static const sharedRequest = '/s/:token';

  /// OS links may arrive as absolute HTTPS URIs or as local router paths.
  static bool isSharedRequest(Uri uri) {
    if ((uri.hasScheme || uri.hasAuthority) &&
        (uri.scheme != 'https' || uri.authority != 'guiahn.com')) {
      return false;
    }
    final parts = uri.pathSegments;
    return parts.length == 2 && parts.first == 's' && parts.last.isNotEmpty;
  }

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String registerUser = '/register/user';
  static const String registerWorkshop = '/register/workshop';
  static const String registerMechanic = '/register/mechanic';
  static const String registerStore = '/register/store';
  static const String registerVehicles = '/register/vehicles';
  static const String forgotPassword = '/forgot-password';

  // ── Home ──────────────────────────────────────────────────────────────────
  static const String home = '/home';
  static const String allyInvitation = '$home?aliados=1';
  static const String workshops = '/workshops';
  static const String mechanics = '/mechanics-list';

  // ── Notificaciones ───────────────────────────────────────────────────────
  static const String notifications = '/notifications';

  // ── Proveedores: Mecánicos, Talleres y Tiendas ────────────────────────────
  static const String mechanicDetail = '/mechanics/:id';
  static String mechanicDetailPath(String id) => '/mechanics/$id';
  static const String workshopDetail = '/workshops/:id';
  static String workshopDetailPath(String id) => '/workshops/$id';
  static const String storeDetail = '/stores/:id';
  static String storeDetailPath(String id) => '/stores/$id';
  static String storeDetailForReviewPath(
    String id, {
    required String offerId,
  }) =>
      Uri(
        path: storeDetailPath(id),
        queryParameters: {'reviewOfferId': offerId},
      ).toString();

  // ── Vehículos ─────────────────────────────────────────────────────────────
  static const String vehicles = '/vehicles';

  // ── Chats ─────────────────────────────────────────────────────────────────
  static const String chatInbox = '/chats';
  static String chatConversationPath(String conversationId) =>
      '/chats/$conversationId';

  // ── Compras / Ventas ─────────────────────────────────────────────────────
  static const String purchases = '/purchases';
  static String purchaseDetailPath(String requestId) => '/purchases/$requestId';
  static const String sales = '/sales';
  static String saleDetailPath(String requestId) => '/sales/$requestId';

  // ── Reseñas ───────────────────────────────────────────────────────────────
  static const String providerReviews = '/reviews/:targetId';
  static String providerReviewsPath(String targetId,
          {ReviewTargetProfile profile = ReviewTargetProfile.mechanic}) =>
      Uri(
          path: '/reviews/$targetId',
          queryParameters: {'profile': profile.value}).toString();
  static String receivedReviewsPath(String targetId,
          {ReviewTargetProfile profile = ReviewTargetProfile.mechanic}) =>
      Uri(
        path: '/reviews/$targetId',
        queryParameters: {'view': 'received', 'profile': profile.value},
      ).toString();
  static const String pendingReviews = '/reviews-pending';
  static const String reviewEditor = '/review-editor';

  static String reviewEditorPath({
    String? targetId,
    String? conversationId,
    String? offerId,
    required String providerName,
    bool readOnly = false,
    ReviewTargetProfile? profile,
  }) {
    return Uri(
      path: reviewEditor,
      queryParameters: {
        if (targetId?.trim().isNotEmpty == true) 'targetId': targetId!.trim(),
        if (conversationId?.trim().isNotEmpty == true)
          'conversationId': conversationId!.trim(),
        if (offerId?.trim().isNotEmpty == true) 'offerId': offerId!.trim(),
        'providerName': providerName,
        'profile': (profile ??
                (offerId == null
                    ? ReviewTargetProfile.mechanic
                    : ReviewTargetProfile.store))
            .value,
        if (readOnly) 'readOnly': 'true',
      },
    ).toString();
  }
}

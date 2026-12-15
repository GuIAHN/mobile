import 'dart:convert';
import '../domain/enums/user_role.dart';
import '../router/route_names.dart';

/// Traduce el contrato semántico de una notificación a una ruta interna.
///
/// El backend histórico no enviaba `tipo` en FCM, por eso la resolución
/// también reconoce los identificadores presentes en `data`.
abstract class NotificationRouteResolver {
  NotificationRouteResolver._();

  static bool isSaleConsensusEvent(String type) => const {
        'offer.delivery_marked',
        'offer.delivery_reminder',
        'sale_case.opened',
        'sale_case.escalated',
        'sale_case.resolved',
      }.contains(type);

  static UserRole? requiredProfile(
      {required String type, required Map<String, dynamic> data}) {
    final explicit = UserRole.fromString(
        _value(data, const ['profile', 'targetProfile', 'receiverRole']));
    if (explicit == UserRole.store || explicit == UserRole.workshop) {
      return explicit;
    }
    if (type == 'offer.request_changed' || type == 'search.matched') {
      return UserRole.store;
    }
    if (type == 'offer.updated' ||
        type == 'offer.inquiry' ||
        type == 'offer.created' ||
        type == 'offer.received') {
      return UserRole.workshop;
    }
    if (_value(data, const ['consumerId', 'consumer_id']) != null) {
      return UserRole.store;
    }
    if (_value(data, const ['storeUserId', 'store_user_id']) != null) {
      return UserRole.workshop;
    }
    return profileForDestination(resolve(type: type, data: data));
  }

  static UserRole? profileForDestination(String destination) {
    final path = Uri.tryParse(destination)?.path ?? '';
    if (path == '/sales' || path.startsWith('/sales/')) return UserRole.store;
    if (path == '/purchases' || path.startsWith('/purchases/')) {
      return UserRole.workshop;
    }
    return null;
  }

  static String resolve({
    required String type,
    required Map<String, dynamic> data,
  }) {
    if (type == 'guia_ally.invited') return RouteNames.allyInvitation;
    final explicitRoute =
        _value(data, const ['route', 'deepLink', 'deep_link']);

    final conversationId = _value(
      data,
      const ['conversationId', 'conversation_id'],
    );
    final requestId = _value(
      data,
      const [
        'searchRequestId',
        'search_request_id',
        'requestId',
        'request_id',
      ],
    );
    final searchId = _value(data, const ['searchId', 'search_id']);

    if (type == 'offer.request_changed') {
      if (conversationId != null) {
        return RouteNames.chatConversationPath(conversationId);
      }
      if (requestId != null) return RouteNames.saleDetailPath(requestId);
    }
    if (type == 'offer.updated') {
      final path = conversationId != null
          ? RouteNames.chatConversationPath(conversationId)
          : requestId != null
              ? RouteNames.purchaseDetailPath(requestId)
              : null;
      if (path != null) {
        Object? raw = data['changed'];
        if (raw is String) {
          try {
            raw = jsonDecode(raw);
          } catch (_) {}
        }
        if (raw is String) raw = raw.split(',');
        final fields = raw is List ? raw.whereType<String>().join(',') : '';
        return Uri(path: path, queryParameters: {
          'offerUpdated': _value(data, const ['offerId', 'offer_id']) ?? 'true',
          if (fields.isNotEmpty) 'changed': fields,
        }).toString();
      }
    }
    if (isSaleConsensusEvent(type) && conversationId != null) {
      return RouteNames.chatConversationPath(conversationId);
    }
    if (_isSafeInternalRoute(explicitRoute)) return explicitRoute!;
    if ((type.startsWith('message.') || type == 'offer.inquiry') &&
        conversationId != null) {
      return RouteNames.chatConversationPath(conversationId);
    }

    // En las notificaciones de una operación ya comprada, la presencia del
    // participante contrario identifica de forma estable el lado receptor.
    if (_value(data, const ['consumerId', 'consumer_id']) != null &&
        requestId != null) {
      return RouteNames.saleDetailPath(requestId);
    }
    if (_value(data, const ['storeUserId', 'store_user_id']) != null &&
        requestId != null) {
      return RouteNames.purchaseDetailPath(requestId);
    }

    if (type == 'search.matched' || (searchId != null && requestId == null)) {
      return searchId == null
          ? RouteNames.sales
          : RouteNames.saleDetailPath(searchId);
    }

    if (requestId != null) {
      return RouteNames.purchaseDetailPath(requestId);
    }

    if (conversationId != null) {
      return RouteNames.chatConversationPath(conversationId);
    }

    if (type.startsWith('settlement.') || type.startsWith('user.')) {
      return RouteNames.home;
    }

    return RouteNames.notifications;
  }

  static String? _value(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final raw = data[key];
      final value = raw?.toString().trim();
      if (value != null && value.isNotEmpty && value != 'null') return value;
    }
    return null;
  }

  static bool _isSafeInternalRoute(String? route) {
    if (route == null || !route.startsWith('/') || route.startsWith('//')) {
      return false;
    }
    return !route.contains('://');
  }
}

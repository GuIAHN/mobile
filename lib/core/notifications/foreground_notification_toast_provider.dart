import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/socket_service.dart';
import '../providers/current_user_provider.dart';
import '../../shared/utils/buyer_identity.dart';
import 'notification_provider.dart';
import 'notification_type.dart';
import 'notification_route_resolver.dart';

/// Escucha global del evento `notification.new` (WebSocket) para mostrar el
/// toast interno [AppNotificationToast] cuando la app está en foreground.
final foregroundNotificationToastProvider = Provider<void>((ref) {
  final socketService = ref.watch(socketServiceProvider);

  final sub = socketService.onNotification.listen((data) {
    final cuerpo = data['cuerpo']?.toString() ?? '';
    if (cuerpo.isEmpty) return;

    final tipo = data['tipo']?.toString() ?? '';
    var titulo = data['titulo']?.toString();
    var mensaje = cuerpo;

    final rawPayload = data['data'];
    final payload = rawPayload is Map
        ? Map<String, dynamic>.from(rawPayload)
        : const <String, dynamic>{};
    final destinationPath = NotificationRouteResolver.resolve(
      type: tipo,
      data: payload,
    );

    if (tipo == 'message.new') {
      if (ref.read(currentRoleProvider).isStore) {
        // Notifications carry no confirmed purchase status. Keep the sender
        // generic here; the destination chat resolves its current identity.
        titulo = BuyerIdentity.aliasFromMessage(cuerpo);
        mensaje = BuyerIdentity.hiddenMessagePreview;
      } else {
        final separator = cuerpo.indexOf(':');
        if (separator > 0 && separator < cuerpo.length - 1) {
          titulo = cuerpo.substring(0, separator).trim();
          mensaje = cuerpo.substring(separator + 1).trim();
        }
      }
    }

    ref.read(notificationProvider.notifier).show(
          type: _typeForTipo(tipo),
          title: titulo,
          message: mensaje,
          sourceId: (data['id'] ?? data['_id'])?.toString(),
          destinationPath: destinationPath,
          targetProfile: NotificationRouteResolver.requiredProfile(
                  type: tipo, data: payload)
              ?.value,
        );
  });

  ref.onDispose(sub.cancel);
});

/// Mapea el `tipo` de notificación del backend al tipo semántico del toast.
NotificationType _typeForTipo(String tipo) {
  switch (tipo) {
    case 'message.new':
      return NotificationType.message;
    case 'user.rejected':
    case 'settlement.rejected':
    case 'offer.cancelled':
      return NotificationType.error;
    case 'offer.delivery_reminder':
    case 'sale_case.opened':
    case 'sale_case.escalated':
    case 'search.no_store_available':
      return NotificationType.warning;
    case 'user.approved':
    case 'settlement.approved':
      return NotificationType.success;
    default:
      return NotificationType.info;
  }
}

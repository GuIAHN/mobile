/// Estado de una oferta/cotización o de una solicitud de búsqueda sin oferta.
/// Mapea al enum `OfferStatus` de Prisma en el backend (`SENT`, `ACCEPTED`,
/// `DISCARDED`, `BOUGHT`, `DELIVERED`, `CANCELLED`), más estados que solo existen en el
/// cliente (`noOffers`, `offersReceived`, `unquoted`, `noQuoteYet`) para las
/// cards que muestran una solicitud o chat antes de que exista una oferta.
enum OfferStatus {
  /// Solicitud sin ninguna oferta todavía (vista consumidor).
  noOffers,

  /// Solicitud con ofertas recibidas, pendiente de revisión (vista consumidor).
  offersReceived,

  /// Solicitud sin cotizar por esta tienda (vista tienda) — acción pendiente.
  unquoted,

  /// Chat sin cotización formal adjunta (vista tienda, "Mis Chats"). A
  /// diferencia de [unquoted], no implica una acción pendiente: es una
  /// conversación directa que nunca tuvo o ya no tiene una oferta asociada.
  noQuoteYet,

  /// Cotización enviada, pendiente de decisión del consumidor.
  sent,

  /// Cotización aceptada por el consumidor pero todavía no comprada.
  accepted,

  /// Oferta descartada (el consumidor eligió otra).
  discarded,

  /// Oferta comprada, pendiente de entrega.
  bought,

  /// Oferta entregada — ciclo cerrado.
  delivered,

  /// Compra cancelada por el comprador o automáticamente por el sistema.
  cancelled,

  /// Fallback tolerante para valores futuros enviados por el backend.
  unknown,
}

extension OfferStatusX on OfferStatus {
  /// CANCELLED retains identity because cancellation follows a confirmed buy.
  bool get revealsIdentity =>
      this == OfferStatus.bought ||
      this == OfferStatus.delivered ||
      this == OfferStatus.cancelled;

  /// Parsea el string crudo del backend (`offerStatus`/`bestOfferStatus`).
  /// [hasOffer] distingue entre "sin ofertas" (solicitud) y "sin cotizar"
  /// (tienda) cuando el status es null.
  static OfferStatus fromApi(String? status, {bool hasOffer = false}) {
    switch (status) {
      case 'SENT':
        return OfferStatus.sent;
      case 'ACCEPTED':
        return OfferStatus.accepted;
      case 'DISCARDED':
        return OfferStatus.discarded;
      case 'BOUGHT':
        return OfferStatus.bought;
      case 'DELIVERED':
        return OfferStatus.delivered;
      case 'CANCELLED':
        return OfferStatus.cancelled;
      default:
        if (status == null || status.isEmpty) {
          return hasOffer ? OfferStatus.sent : OfferStatus.unquoted;
        }
        return OfferStatus.unknown;
    }
  }

  String get label {
    switch (this) {
      case OfferStatus.noOffers:
        return 'BUSCANDO';
      case OfferStatus.offersReceived:
        return 'OFERTAS RECIBIDAS';
      case OfferStatus.unquoted:
        return 'NUEVA SOLICITUD';
      case OfferStatus.noQuoteYet:
        return 'CHAT EN PROGRESO';
      case OfferStatus.sent:
      case OfferStatus.accepted:
        return 'COTIZADA';
      case OfferStatus.discarded:
        return 'OTRA OFERTA ELEGIDA';
      case OfferStatus.bought:
        return '¡VENDIDA!';
      case OfferStatus.delivered:
        return 'ENTREGADA';
      case OfferStatus.cancelled:
        return 'CANCELADA';
      case OfferStatus.unknown:
        return 'ESTADO ACTUALIZADO';
    }
  }

  /// Etiqueta desde la perspectiva del consumidor (vista "mis solicitudes").
  String get consumerLabel {
    switch (this) {
      case OfferStatus.bought:
        return 'COMPRADA';
      case OfferStatus.discarded:
        return 'CERRADA';
      case OfferStatus.cancelled:
        return 'CANCELADA';
      default:
        return label;
    }
  }
}

import 'package:equatable/equatable.dart';

class UploadRateLimitedFailure extends Failure {
  const UploadRateLimitedFailure()
      : super(
            code: 429,
            message:
                'Alcanzaste el límite de 60 fotos por hora. Espera antes de reintentar; las fotos que ya cargaste se conservan.');
}

class RequestNotEditableFailure extends Failure {
  const RequestNotEditableFailure()
      : super(
            message:
                'Esta solicitud ya no se puede editar: venció o fue cerrada.',
            code: 409);
}

class OfferPriceChangedFailure extends Failure {
  final double? totalCost;

  const OfferPriceChangedFailure({this.totalCost})
      : super(
            message:
                'La oferta cambió de precio. Revisa el total actualizado y confirma de nuevo.',
            code: 409);

  @override
  List<Object?> get props => [...super.props, totalCost];
}

class RequestPhotoHistoryFullFailure extends Failure {
  const RequestPhotoHistoryFullFailure()
      : super(
            message:
                'Esta solicitud alcanzó el límite de 20 fotos distintas, incluidas las retiradas. Quita las fotos nuevas o restaura una de las que retiraste en esta edición. Eliminar fotos no libera espacio en el historial.',
            code: 422);
}

class RequestPhotosUnavailableFailure extends Failure {
  const RequestPhotosUnavailableFailure()
      : super(
            message:
                'Una o más fotos ya no están disponibles. Vuelve a cargarlas o elimínalas para continuar.',
            code: 422);
}

/// Jerarquía de fallos del dominio.
/// Usado con `Either<Failure, T>` de dartz.
/// Las clases de Failure NO conocen Dio ni HTTP — son puro dominio.
abstract class Failure extends Equatable {
  final String message;
  final int? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

// ── Fallos de red ─────────────────────────────────────────────────────────

/// No hay conexión a internet.
class NetworkFailure extends Failure {
  const NetworkFailure({super.message = 'Sin conexión a internet.'});
}

/// El servidor respondió con un error (4xx / 5xx).
class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.code});
}

enum RequestUnavailableReason { soldByAnotherStore, expired, closed }

/// A server-confirmed state change, rather than a retryable chat failure.
class RequestUnavailableFailure extends Failure {
  final RequestUnavailableReason reason;

  const RequestUnavailableFailure(this.reason)
      : super(
          code: 409,
          message: reason == RequestUnavailableReason.soldByAnotherStore
              ? 'Esta solicitud ya fue vendida por otra tienda.'
              : reason == RequestUnavailableReason.expired
                  ? 'Esta solicitud ya expiró.'
                  : 'Esta solicitud ya no está disponible.',
        );

  @override
  List<Object?> get props => [...super.props, reason];
}

/// Tiempo de espera agotado.
class TimeoutFailure extends Failure {
  const TimeoutFailure({super.message = 'Tiempo de espera agotado.'});
}

// ── Fallos de autenticación ───────────────────────────────────────────────

/// Token expirado o inválido (401).
class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(
      {super.message = 'Sesión expirada. Inicia sesión nuevamente.'});
}

/// Sin permisos para la acción (403).
class ForbiddenFailure extends Failure {
  const ForbiddenFailure(
      {super.message = 'No tienes permisos para esta acción.'});
}

// ── Fallos de datos ───────────────────────────────────────────────────────

/// Recurso no encontrado (404).
class NotFoundFailure extends Failure {
  const NotFoundFailure({super.message = 'Recurso no encontrado.'});
}

/// Error al parsear la respuesta JSON.
class ParseFailure extends Failure {
  const ParseFailure(
      {super.message = 'Error al procesar la respuesta del servidor.'});
}

/// Error de validación (422).
class ValidationFailure extends Failure {
  final Map<String, List<String>>? errors;

  const ValidationFailure({
    super.message = 'Datos inválidos.',
    this.errors,
  });

  @override
  List<Object?> get props => [message, code, errors];
}

// ── Fallo genérico ────────────────────────────────────────────────────────

/// Cualquier error no categorizado.
class UnexpectedFailure extends Failure {
  const UnexpectedFailure({super.message = 'Ocurrió un error inesperado.'});
}

class SocialNotRegisteredFailure extends Failure {
  final String email;
  final String name;
  final String sub;

  const SocialNotRegisteredFailure({
    required this.email,
    required this.name,
    required this.sub,
    super.message = 'Usuario no registrado en el sistema.',
  });

  @override
  List<Object?> get props => [message, code, email, name, sub];
}

enum SellerFailureReason { nameTaken, limitReached, notAvailable, locked }

class SellerFailure extends Failure {
  const SellerFailure(this.reason)
      : super(
            message: reason == SellerFailureReason.nameTaken
                ? 'Ya tienes un vendedor con ese nombre.'
                : reason == SellerFailureReason.limitReached
                    ? 'Puedes tener hasta 50 vendedores activos.'
                    : reason == SellerFailureReason.locked
                        ? 'La compra ya se realizó. No puedes cambiar el vendedor.'
                        : 'Este vendedor ya no está disponible. Selecciona otro en Perfil → Vendedores o continúa sin vendedor.');
  final SellerFailureReason reason;
  @override
  List<Object?> get props => [...super.props, reason];
}

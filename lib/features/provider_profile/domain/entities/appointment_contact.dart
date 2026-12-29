import 'package:equatable/equatable.dart';

/// Datos del perfil activo para una única apertura del formulario.
class AppointmentContact extends Equatable {
  const AppointmentContact({
    required this.name,
    required this.email,
    required this.document,
    this.phone,
  });

  final String name;
  final String email;

  /// Cédula del mecánico o RIF del taller, si está registrado.
  final String? document;

  /// Número del perfil, con su prefijo y ceros iniciales.
  final String? phone;

  @override
  List<Object?> get props => [name, email, document, phone];

  @override
  bool get stringify => false;
}

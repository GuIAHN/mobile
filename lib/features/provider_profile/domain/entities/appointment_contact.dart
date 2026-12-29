import 'package:equatable/equatable.dart';

/// Datos del perfil activo para una única apertura del formulario.
class AppointmentContact extends Equatable {
  const AppointmentContact({
    required this.name,
    required this.email,
    required this.document,
  });

  final String name;
  final String email;

  /// Cédula del mecánico o RIF del taller, si está registrado.
  final String? document;

  @override
  List<Object?> get props => [name, email, document];

  @override
  bool get stringify => false;
}

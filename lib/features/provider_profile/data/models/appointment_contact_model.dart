import '../../../../core/domain/entities/user.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/appointment_contact.dart';

class AppointmentContactModel extends AppointmentContact {
  const AppointmentContactModel({
    required super.name,
    required super.email,
    required super.document,
  });

  factory AppointmentContactModel.fromJson(
    Map<String, dynamic> json,
    User user,
  ) {
    // El id de /mechanics/me pertenece al perfil, no a la cuenta.
    final owner = json['user'];
    if (user.id.isEmpty ||
        json['userId'] != user.id ||
        json['isWorkshop'] != user.role.isWorkshop ||
        (owner != null &&
            (owner is! Map ||
                owner['id'] != user.id ||
                owner['userType'] != user.role.value))) {
      throw const ParseException();
    }

    String field(String key, String fallback) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      return fallback.trim();
    }

    return AppointmentContactModel(
      name: field('name', user.name),
      email: field('email', user.email),
      document: _document(json['identification'], user.role.isWorkshop),
    );
  }

  static String? _document(Object? identification, bool isWorkshop) {
    if (identification is! Map) return null;
    final prefix = identification['prefix'];
    final number = identification['number'];
    if (prefix is! String || number is! String) return null;
    final type = prefix.trim().toUpperCase();
    final digits = number.trim();
    final allowed = isWorkshop ? type == 'J' : type == 'V' || type == 'E';
    if (!allowed || !RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
    return '$type-$digits';
  }
}

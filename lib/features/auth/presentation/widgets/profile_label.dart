import '../../../../core/domain/enums/user_role.dart';

String profileLabel(UserRole role) => role.isStore ? 'Tienda' : 'Taller';

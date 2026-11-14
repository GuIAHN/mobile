import 'package:equatable/equatable.dart';

/// Internal store identity. Never a login or a customer-facing provider.
class StoreSeller extends Equatable {
  const StoreSeller(
      {required this.id, required this.name, this.deleted = false});
  final String id;
  final String name;
  final bool deleted;
  @override
  List<Object?> get props => [id, name, deleted];
}

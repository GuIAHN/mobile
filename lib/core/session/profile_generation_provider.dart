import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Only profile-owned providers depend on this scoped boundary. Account state
/// keeps using sessionGenerationProvider in the root container.
final profileGenerationProvider = Provider<int?>((ref) => null);

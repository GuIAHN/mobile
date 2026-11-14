import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'profile_transport_gate.dart';

/// Frozen by ProfileDataScope, including for providers rebuilt during teardown.
final profileContextEpochProvider = Provider<int>(
  (ref) => ref.read(profileTransportGateProvider).epoch,
);

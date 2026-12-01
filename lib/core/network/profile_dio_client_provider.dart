import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../session/profile_context_epoch_provider.dart';
import '../session/profile_generation_provider.dart';
import 'dio_client.dart';

/// Private operations receive a frozen transport epoch without overriding the
/// account client used by authentication, refresh, push or notifications.
final profileDioClientProvider = Provider<DioClient>((ref) {
  final generation = ref.watch(profileGenerationProvider);
  final accountClient = ref.watch(dioClientProvider);
  if (generation == null) return accountClient;
  final client =
      DioClient(ref, profileEpoch: ref.watch(profileContextEpochProvider));
  ref.onDispose(() => client.dio.close(force: true));
  return client;
}, dependencies: [
  dioClientProvider,
  profileGenerationProvider,
  profileContextEpochProvider,
]);

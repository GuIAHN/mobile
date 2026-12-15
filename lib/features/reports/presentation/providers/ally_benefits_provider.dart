import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/ally_benefits_dependencies.dart';
import '../../../../core/session/session_generation_provider.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../shared/refresh/app_data_refresh.dart';
import '../../domain/entities/ally_benefits.dart';

final allyBenefitsProvider =
    FutureProvider.autoDispose<CurrentAllyMonth>((ref) async {
  ref.watch(sessionGenerationProvider);
  ref.watch(appDataRefreshProvider
      .select((areas) => areas[AppDataArea.salesMetrics]));
  final notices =
      ref.watch(socketServiceProvider).onNotification.listen((event) {
    if (event['tipo'] == 'guia_ally.invited') ref.invalidateSelf();
  });
  ref.onDispose(notices.cancel);
  final getMonth = ref.watch(getCurrentAllyMonthUseCaseProvider);
  final requestAge = WidgetsBinding.instance.samplingClock.stopwatch();
  Timer? rollover;
  var disposed = false;
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    disposed = true;
    requestAge.stop();
    rollover?.cancel();
    lifecycle.dispose();
  });

  // The server computes the lifetime during the request. Measuring from send
  // time prevents a late response from republishing the previous month.
  for (var attempt = 0; attempt < 2; attempt++) {
    requestAge
      ..reset()
      ..start();
    final result = await getMonth();
    if (disposed) return result;
    if (requestAge.elapsed >= result.refreshAfter) continue;

    // Browsers limit a single timer to about 24.8 days. Long months can wake
    // in two steps without making an intermediate network request.
    void schedule() {
      final remaining = result.refreshAfter - requestAge.elapsed;
      const maxDelay = Duration(days: 20);
      rollover = remaining > maxDelay
          ? Timer(maxDelay, schedule)
          : Timer(remaining, ref.invalidateSelf);
    }

    schedule();
    return result;
  }
  throw StateError('La consulta venció antes de recibir el mes vigente.');
}, dependencies: [
  sessionGenerationProvider,
  appDataRefreshProvider,
  getCurrentAllyMonthUseCaseProvider
]);

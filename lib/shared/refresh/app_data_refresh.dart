import '../../core/session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppDataArea { requests, providerDirectory, purchases, salesMetrics }

/// Cross-feature refresh signal; contains no feature providers or HTTP clients.
class AppDataRefresh extends StateNotifier<Map<AppDataArea, int>> {
  AppDataRefresh() : super(const {});
  void refresh(Set<AppDataArea> areas) {
    state = {...state, for (final area in areas) area: (state[area] ?? 0) + 1};
  }
}

final appDataRefreshProvider =
    StateNotifierProvider<AppDataRefresh, Map<AppDataArea, int>>((ref) {
  ref.watch(profileGenerationProvider);
  return AppDataRefresh();
}, dependencies: [profileGenerationProvider]);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'profile_generation_provider.dart';
import 'session_generation_provider.dart';

enum MainNavigationTab { home, purchases, requests, profile }

final homeTabProvider = StateProvider<MainNavigationTab>((ref) {
  ref.watch(sessionGenerationProvider);
  return MainNavigationTab.home;
}, dependencies: [profileGenerationProvider, sessionGenerationProvider]);

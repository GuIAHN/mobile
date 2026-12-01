import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Account-wide signal; profile data itself lives in the current child scope.
final homeRefreshRevisionProvider = StateProvider<int>((ref) => 0);

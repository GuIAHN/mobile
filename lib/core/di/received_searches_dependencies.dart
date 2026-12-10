import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../../features/shared_request/data/received_searches_api.dart';
import '../../features/shared_request/domain/shared_request.dart';

final receivedSearchesProvider = Provider.autoDispose<ReceivedSearches>(
    (ref) => ReceivedSearchesApi(ref.watch(profileDioClientProvider).dio),
    dependencies: [profileDioClientProvider]);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import '../../features/notifications/data/datasources/notifications_remote_datasource.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/domain/usecases/get_unread_notifications_count_usecase.dart';
import '../../features/notifications/domain/usecases/get_unread_notifications_usecase.dart';
import '../../features/notifications/domain/usecases/mark_all_notifications_read_usecase.dart';
import '../../features/notifications/domain/usecases/mark_notification_read_usecase.dart';

final notificationsRemoteDatasourceProvider =
    Provider<NotificationsRemoteDatasource>((ref) {
  return NotificationsRemoteDatasource(ref.watch(dioClientProvider));
});

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) {
  return NotificationsRepositoryImpl(
    ref.watch(notificationsRemoteDatasourceProvider),
  );
});

final getUnreadNotificationsUseCaseProvider =
    Provider<GetUnreadNotificationsUseCase>((ref) {
  return GetUnreadNotificationsUseCase(
    ref.watch(notificationsRepositoryProvider),
  );
});

final markNotificationReadUseCaseProvider =
    Provider<MarkNotificationReadUseCase>((ref) {
  return MarkNotificationReadUseCase(
    ref.watch(notificationsRepositoryProvider),
  );
});

final markAllNotificationsReadUseCaseProvider =
    Provider<MarkAllNotificationsReadUseCase>((ref) {
  return MarkAllNotificationsReadUseCase(
    ref.watch(notificationsRepositoryProvider),
  );
});

final getUnreadNotificationsCountUseCaseProvider =
    Provider<GetUnreadNotificationsCountUseCase>((ref) {
  return GetUnreadNotificationsCountUseCase(
    ref.watch(notificationsRepositoryProvider),
  );
});

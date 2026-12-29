import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart' as app_providers;
import '../../data/repositories/notification_repository_impl.dart';
import '../../domain/models/notification.dart';
import '../../domain/repositories/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl();
});

class NotificationsNotifier extends AsyncNotifier<List<Notification>> {
  @override
  Future<List<Notification>> build() async {
    final userId = ref.watch(app_providers.currentUserIdProvider);
    if (userId == null) return const [];

    final repository = ref.watch(notificationRepositoryProvider);
    return repository.getNotifications(userId);
  }

  Future<void> markAsRead(String notificationId) async {
    final userId = ref.read(app_providers.currentUserIdProvider);
    if (userId == null) return;

    final repository = ref.read(notificationRepositoryProvider);
    await repository.markAsRead(userId, notificationId);
    state = AsyncData(await repository.getNotifications(userId));
  }

  Future<void> markAllAsRead() async {
    final userId = ref.read(app_providers.currentUserIdProvider);
    if (userId == null) return;

    final repository = ref.read(notificationRepositoryProvider);
    await repository.markAllAsRead(userId);
    state = AsyncData(await repository.getNotifications(userId));
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(notificationRepositoryProvider);
      final userId = ref.read(app_providers.currentUserIdProvider);
      if (userId == null) return const [];

      return repository.getNotifications(userId);
    });
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, List<Notification>>(
  NotificationsNotifier.new,
);

final liveNotificationsProvider = StreamProvider<List<Notification>>((ref) {
  final userId = ref.watch(app_providers.currentUserIdProvider);
  if (userId == null) return Stream.value(const []);
  final repository = ref.watch(notificationRepositoryProvider);
  if (repository is LiveNotificationRepository) {
    return (repository as LiveNotificationRepository).watchNotifications(userId);
  }
  ref.watch(notificationsProvider);
  return Stream.fromFuture(repository.getNotifications(userId));
});

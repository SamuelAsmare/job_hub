import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app_providers;
import 'package:job_hub/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:job_hub/features/notifications/domain/models/notification.dart';
import 'package:job_hub/features/notifications/domain/repositories/notification_repository.dart';
import 'package:job_hub/features/notifications/presentation/providers/notification_provider.dart';

class FailingNotificationRepository implements NotificationRepository {
  @override
  Future<List<Notification>> getNotifications(String userId) async {
    throw Exception('Database connection failed');
  }

  @override
  Future<void> markAllAsRead(String userId) async {}

  @override
  Future<void> markAsRead(String userId, String notificationId) async {}
}

void main() {
  group('NotificationsNotifier Provider', () {
    late Notification testNotification1;
    late Notification testNotification2;
    late FakeFirebaseFirestore firestore;
    late NotificationRepositoryImpl repository;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      testNotification1 = Notification(
        id: 'notif_1',
        userId: 'user_001',
        title: 'App Update',
        message: 'Your profile was viewed.',
        type: 'application_status',
        isRead: false,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      );

      testNotification2 = Notification(
        id: 'notif_2',
        userId: 'user_001',
        title: 'Interview Request',
        message: 'TechCorp sent an invite.',
        type: 'message',
        isRead: false,
        createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
      );

      repository = NotificationRepositoryImpl(firestore: firestore);
      for (final notification in [testNotification1, testNotification2]) {
        await firestore.collection('notifications').doc(notification.id).set({
          'id': notification.id,
          'userId': notification.userId,
          'title': notification.title,
          'message': notification.message,
          'type': notification.type,
          'isRead': notification.isRead,
          'createdAt': Timestamp.fromDate(notification.createdAt),
        });
      }
    });

    test('loads notifications for the authenticated user', () async {
      final container = ProviderContainer(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(repository),
          app_providers.currentUserIdProvider.overrideWithValue('user_001'),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider active
      container.listen(notificationsProvider, (_, __) {});

      final asyncValue = await container.read(notificationsProvider.future);
      expect(asyncValue.length, 2);
      expect(asyncValue.map((n) => n.id), containsAll(['notif_1', 'notif_2']));
    });

    test('marking one notification as read updates provider state', () async {
      final container = ProviderContainer(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(repository),
          app_providers.currentUserIdProvider.overrideWithValue('user_001'),
        ],
      );
      addTearDown(container.dispose);

      container.listen(notificationsProvider, (_, __) {});
      await container.read(notificationsProvider.future);

      await container
          .read(notificationsProvider.notifier)
          .markAsRead('notif_1');

      final updatedState = container.read(notificationsProvider).asData?.value;
      expect(updatedState, isNotNull);
      final notif1 = updatedState!.firstWhere((n) => n.id == 'notif_1');
      final notif2 = updatedState.firstWhere((n) => n.id == 'notif_2');

      expect(notif1.isRead, isTrue);
      expect(notif2.isRead, isFalse);
    });

    test('marking all notifications as read updates provider state', () async {
      final container = ProviderContainer(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(repository),
          app_providers.currentUserIdProvider.overrideWithValue('user_001'),
        ],
      );
      addTearDown(container.dispose);

      container.listen(notificationsProvider, (_, __) {});
      await container.read(notificationsProvider.future);

      await container.read(notificationsProvider.notifier).markAllAsRead();

      final updatedState = container.read(notificationsProvider).asData?.value;
      expect(updatedState, isNotNull);
      expect(updatedState!.every((n) => n.isRead), isTrue);
    });

    test('exposes error state when repository throws exception', () async {
      final container = ProviderContainer(
        overrides: [
          notificationRepositoryProvider
              .overrideWithValue(FailingNotificationRepository()),
          app_providers.currentUserIdProvider.overrideWithValue('user_001'),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        notificationsProvider,
        (_, __) {},
        onError: (err, stack) {},
      );

      await Future<void>.delayed(Duration.zero);

      final state = container.read(notificationsProvider);
      expect(state.hasError, isTrue);
      expect(state.error.toString(), contains('Database connection failed'));

      subscription.close();
    });

    test('a null authenticated user does not access the repository', () async {
      final container = ProviderContainer(
        overrides: [
          notificationRepositoryProvider
              .overrideWithValue(FailingNotificationRepository()),
          app_providers.currentUserIdProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(notificationsProvider.future), isEmpty);
      await container
          .read(notificationsProvider.notifier)
          .markAsRead('notif_1');
      await container.read(notificationsProvider.notifier).markAllAsRead();
    });
  });
}

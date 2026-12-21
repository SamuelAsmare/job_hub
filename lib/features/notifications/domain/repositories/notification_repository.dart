import '../models/notification.dart';

abstract class NotificationRepository {
  Future<List<Notification>> getNotifications(String userId);

  Future<void> markAsRead(String userId, String notificationId);

  Future<void> markAllAsRead(String userId);
}

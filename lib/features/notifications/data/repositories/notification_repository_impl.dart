import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/notification.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository, LiveNotificationRepository {
  NotificationRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const _collectionName = 'notifications';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(_collectionName);

  @override
  Stream<List<Notification>> watchNotifications(String userId) {
    if (userId.trim().isEmpty) return Stream.value(const []);
    return _notifications
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map(_notificationFromDocument).toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  @override
  Future<List<Notification>> getNotifications(String userId) async {
    if (userId.trim().isEmpty) return const [];

    final snapshot =
        await _notifications.where('userId', isEqualTo: userId).get();

    final items = snapshot.docs.map(_notificationFromDocument).toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<Notification>.unmodifiable(items);
  }

  @override
  Future<void> markAsRead(String userId, String notificationId) async {
    if (userId.trim().isEmpty || notificationId.trim().isEmpty) return;

    final snapshot = await _notifications
        .where('userId', isEqualTo: userId)
        .where('id', isEqualTo: notificationId)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return;

    final document = snapshot.docs.single;
    if (document.data()['isRead'] == true) return;

    await document.reference.update({'isRead': true});
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    if (userId.trim().isEmpty) return;

    final snapshot = await _notifications
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    if (snapshot.docs.isEmpty) return;

    for (var start = 0; start < snapshot.docs.length; start += 500) {
      final batch = _firestore.batch();
      final end = (start + 500).clamp(0, snapshot.docs.length);
      for (final document in snapshot.docs.sublist(start, end)) {
        batch.update(document.reference, {'isRead': true});
      }
      await batch.commit();
    }
  }

  Notification _notificationFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final createdAt = data['createdAt'];
    if (createdAt is! Timestamp) {
      throw StateError(
        'Notification ${document.id} has an invalid createdAt value.',
      );
    }

    return Notification(
      id: data['id'] as String,
      userId: data['userId'] as String,
      title: data['title'] as String,
      message: data['message'] as String,
      type: data['type'] as String,
      isRead: data['isRead'] as bool,
      createdAt: createdAt.toDate(),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/notification.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const _collectionName = 'notifications';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(_collectionName);

  @override
  Future<List<Notification>> getNotifications(String userId) async {
    if (userId.trim().isEmpty) return const [];

    final snapshot = await _notifications
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();

    return List<Notification>.unmodifiable(
      snapshot.docs
          .where((document) => document.data()['userId'] == userId)
          .map(_notificationFromDocument),
    );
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

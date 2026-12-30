import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:job_hub/features/notifications/domain/models/notification.dart';

void main() {
  group('NotificationRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late NotificationRepositoryImpl repository;

    Future<void> addNotification({
      required String id,
      required String userId,
      required DateTime createdAt,
      bool isRead = false,
    }) {
      return firestore.collection('notifications').doc(id).set({
        'id': id,
        'userId': userId,
        'title': 'Title $id',
        'message': 'Message $id',
        'type': 'application_status',
        'isRead': isRead,
        'createdAt': Timestamp.fromDate(createdAt),
      });
    }

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = NotificationRepositoryImpl(firestore: firestore);
      await addNotification(
        id: 'n1',
        userId: 'user_001',
        createdAt: DateTime(2026, 11, 20, 10),
      );
      await addNotification(
        id: 'n2',
        userId: 'user_001',
        createdAt: DateTime(2026, 11, 21, 10),
      );
      await addNotification(
        id: 'n3',
        userId: 'user_001',
        createdAt: DateTime(2026, 11, 19, 10),
        isRead: true,
      );
      await addNotification(
        id: 'n4',
        userId: 'user_002',
        createdAt: DateTime(2026, 11, 22, 10),
      );
    });

    test('retrieves only the requested user notifications, newest first',
        () async {
      final user1Notifications = await repository.getNotifications('user_001');
      expect(user1Notifications.map((notification) => notification.id),
          ['n2', 'n1', 'n3']);
      expect(
        user1Notifications.first.createdAt,
        DateTime(2026, 11, 21, 10),
      );
      expect(
        user1Notifications.every(
          (notification) => notification.userId == 'user_001',
        ),
        isTrue,
      );

      final user2Notifications = await repository.getNotifications('user_002');
      expect(user2Notifications.map((notification) => notification.id), ['n4']);
      expect(await repository.getNotifications('unknown_user'), isEmpty);
    });

    test('markAsRead updates only the owned notification isRead field',
        () async {
      final ref = firestore.collection('notifications').doc('n1');
      final before = Map<String, dynamic>.from((await ref.get()).data()!);

      await repository.markAsRead('user_001', 'n1');

      final after = Map<String, dynamic>.from((await ref.get()).data()!);
      before['isRead'] = true;
      expect(after, before);
      expect(
        (await firestore.collection('notifications').doc('n4').get())
            .data()!['isRead'],
        isFalse,
      );
    });

    test('markAsRead cannot update a notification owned by another user',
        () async {
      await repository.markAsRead('user_001', 'n4');

      final otherUserNotification =
          await firestore.collection('notifications').doc('n4').get();
      expect(otherUserNotification.data()!['isRead'], isFalse);
    });

    test('markAsRead safely ignores missing notifications', () async {
      await repository.markAsRead('user_001', 'missing');
      expect(await repository.getNotifications('user_001'), hasLength(3));
    });

    test('markAllAsRead updates only unread notifications belonging to user',
        () async {
      final alreadyReadBefore =
          (await firestore.collection('notifications').doc('n3').get()).data()!;
      final otherUserBefore =
          (await firestore.collection('notifications').doc('n4').get()).data()!;

      await repository.markAllAsRead('user_001');

      expect(
        (await repository.getNotifications('user_001'))
            .every((notification) => notification.isRead),
        isTrue,
      );
      expect(
        (await firestore.collection('notifications').doc('n3').get()).data(),
        alreadyReadBefore,
      );
      expect(
        (await firestore.collection('notifications').doc('n4').get()).data(),
        otherUserBefore,
      );
    });

    test('empty collections and empty user IDs are handled safely', () async {
      final emptyRepository =
          NotificationRepositoryImpl(firestore: FakeFirebaseFirestore());
      expect(await emptyRepository.getNotifications('user_001'), isEmpty);
      expect(await emptyRepository.getNotifications(''), isEmpty);
      await emptyRepository.markAsRead('user_001', 'missing');
      await emptyRepository.markAsRead('', 'n1');
      await emptyRepository.markAllAsRead('user_001');
      await emptyRepository.markAllAsRead('');
    });

    test('returns an immutable notification list', () async {
      final notifications = await repository.getNotifications('user_001');
      expect(
        () => (notifications as dynamic).add(
          Notification(
            id: 'other',
            userId: 'user_001',
            title: 'Title',
            message: 'Message',
            type: 'system',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('failure path: throws StateError when stored notification has invalid createdAt',
        () async {
      await firestore.collection('notifications').doc('bad_notif').set({
        'id': 'bad_notif',
        'userId': 'user_001',
        'title': 'Corrupted',
        'message': 'Missing timestamp',
        'type': 'system',
        'isRead': false,
        'createdAt': 'not-a-timestamp',
      });

      await expectLater(
        () => repository.getNotifications('user_001'),
        throwsStateError,
      );
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/notifications/domain/models/notification.dart';
import 'package:job_hub/features/notifications/presentation/providers/notification_provider.dart';
import 'package:job_hub/features/notifications/presentation/widgets/notification_indicator.dart';

void main() {
  AppNotification buildNotification({
    required String id,
    required bool isRead,
  }) {
    return AppNotification(
      id: id,
      userId: 'user_1',
      title: 'Title $id',
      message: 'Message $id',
      type: 'application_status',
      isRead: isRead,
      createdAt: DateTime(2026, 12, 30),
    );
  }

  Widget buildSubject(List<AppNotification> items) {
    return ProviderScope(
      overrides: [
        liveNotificationsProvider.overrideWith((ref) => Stream.value(items)),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: NotificationIndicator(),
        ),
      ),
    );
  }

  testWidgets('hides badge when there are no unread notifications',
      (tester) async {
    await tester.pumpWidget(
      buildSubject([buildNotification(id: 'n1', isRead: true)]),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    final badge = tester.widget<Badge>(find.byType(Badge));
    expect(badge.isLabelVisible, isFalse);
  });

  testWidgets('shows unread count badge when unread notifications exist',
      (tester) async {
    await tester.pumpWidget(
      buildSubject([
        buildNotification(id: 'n1', isRead: false),
        buildNotification(id: 'n2', isRead: false),
        buildNotification(id: 'n3', isRead: true),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.notifications_active), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    final badge = tester.widget<Badge>(find.byType(Badge));
    expect(badge.isLabelVisible, isTrue);
  });

  testWidgets('caps unread badge label at 99+', (tester) async {
    final items = List.generate(
      105,
      (index) => buildNotification(id: 'n$index', isRead: false),
    );
    await tester.pumpWidget(buildSubject(items));
    await tester.pumpAndSettle();

    expect(find.text('99+'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/messaging/domain/models/conversation.dart';
import 'package:job_hub/features/messaging/presentation/providers/message_provider.dart';
import 'package:job_hub/features/messaging/presentation/screens/messages_screen.dart';

void main() {
  final sampleConversation = Conversation(
    id: 'conv_1',
    participantOneId: 'user_1',
    participantOneName: 'Abebe Bikila',
    participantTwoId: 'emp_1',
    participantTwoName: 'Addis Tech',
    lastMessage: 'We would like to schedule an interview.',
    lastMessageAt: DateTime(2026, 12, 28, 10, 30),
    unreadCount: 2,
  );

  group('MessagesScreen', () {
    testWidgets('renders loading state while conversations load', (tester) async {
      final completer = Completer<List<Conversation>>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            conversationsProvider('user_1').overrideWith((_) => completer.future),
          ],
          child: const MaterialApp(home: MessagesScreen(userId: 'user_1')),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders conversation list when data is available', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            conversationsProvider('user_1').overrideWith((_) async => [sampleConversation]),
          ],
          child: const MaterialApp(home: MessagesScreen(userId: 'user_1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Addis Tech'), findsOneWidget);
      expect(find.text('We would like to schedule an interview.'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('renders empty state when there are no conversations', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            conversationsProvider('user_1').overrideWith((_) async => const []),
          ],
          child: const MaterialApp(home: MessagesScreen(userId: 'user_1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No messages yet'), findsOneWidget);
    });

    testWidgets('renders error state and shows retry action', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            conversationsProvider('user_1').overrideWithValue(
              AsyncValue.error(Exception('network error'), StackTrace.current),
            ),
          ],
          child: const MaterialApp(home: MessagesScreen(userId: 'user_1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);
    });
  });
}

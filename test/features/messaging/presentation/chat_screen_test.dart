import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/messaging/domain/models/conversation.dart';
import 'package:job_hub/features/messaging/domain/models/message.dart';
import 'package:job_hub/features/messaging/domain/repositories/message_repository.dart';
import 'package:job_hub/features/messaging/presentation/providers/message_provider.dart';
import 'package:job_hub/features/messaging/presentation/screens/chat_screen.dart';

class _NoopMessageRepository implements MessageRepository {
  @override
  Future<List<Conversation>> getConversations(String userId) async => const [];

  @override
  Future<List<Message>> getMessages(String conversationId) async => const [];

  @override
  Future<Conversation> getOrCreateConversation({
    String? jobId,
    required String currentUserId,
    required String currentUserName,
    required String otherUserId,
    required String otherUserName,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<int> getUnreadMessageCount(String userId) async => 0;

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {}

  @override
  Future<void> sendMessage(Message message) async {}
}

void main() {
  final conversation = Conversation(
    id: 'conv_1',
    participantOneId: 'user_1',
    participantOneName: 'Abebe Bikila',
    participantTwoId: 'emp_1',
    participantTwoName: 'Addis Tech',
    lastMessage: 'Hello',
    lastMessageAt: DateTime(2026, 12, 28, 10, 30),
  );

  final sampleMessage = Message(
    id: 'msg_1',
    conversationId: 'conv_1',
    senderId: 'emp_1',
    receiverId: 'user_1',
    content: 'Welcome to the interview process!',
    sentAt: DateTime(2026, 12, 28, 10, 31),
  );

  group('ChatScreen', () {
    testWidgets('renders loading state while messages load', (tester) async {
      final completer = Completer<List<Message>>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            messageRepositoryProvider.overrideWithValue(_NoopMessageRepository()),
            conversationMessagesProvider('conv_1').overrideWith((_) => completer.future),
          ],
          child: MaterialApp(
            home: ChatScreen(conversation: conversation, currentUserId: 'user_1'),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders messages when data is available', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            messageRepositoryProvider.overrideWithValue(_NoopMessageRepository()),
            conversationMessagesProvider('conv_1').overrideWith((_) async => [sampleMessage]),
          ],
          child: MaterialApp(
            home: ChatScreen(conversation: conversation, currentUserId: 'user_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Addis Tech'), findsOneWidget);
      expect(find.text('Welcome to the interview process!'), findsOneWidget);
    });

    testWidgets('renders empty state when conversation has no messages', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            messageRepositoryProvider.overrideWithValue(_NoopMessageRepository()),
            conversationMessagesProvider('conv_1').overrideWith((_) async => const []),
          ],
          child: MaterialApp(
            home: ChatScreen(conversation: conversation, currentUserId: 'user_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start your conversation.'), findsOneWidget);
    });

    testWidgets('renders error state and shows retry action', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            messageRepositoryProvider.overrideWithValue(_NoopMessageRepository()),
            conversationMessagesProvider('conv_1').overrideWithValue(
              AsyncValue.error(Exception('connection failed'), StackTrace.current),
            ),
          ],
          child: MaterialApp(
            home: ChatScreen(conversation: conversation, currentUserId: 'user_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load messages.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}

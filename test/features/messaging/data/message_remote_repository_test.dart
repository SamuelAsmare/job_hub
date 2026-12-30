import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/features/messaging/data/repositories/message_remote_repository.dart';
import 'package:job_hub/features/messaging/domain/models/message.dart';

void main() {
  group('MessageRemoteRepository', () {
    ApiClient buildClient(MockClientHandler handler) {
      return ApiClient(
        httpClient: MockClient(handler),
        baseUrl: 'http://localhost:5001/test',
        tokenProvider: () async => 'test-token',
      );
    }

    test('getConversations and getUnreadMessageCount return parsed totals',
        () async {
      final repo = MessageRemoteRepository(
        buildClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/test/messages/conversations');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'conv_1',
                  'participantOneId': 'emp_1',
                  'participantTwoId': 'seeker_1',
                  'participantOneName': 'Addis Tech',
                  'participantTwoName': 'Abebe',
                  'lastMessage': 'Hello!',
                  'lastMessageAt': '2026-12-28T10:00:00.000Z',
                  'unreadCount': 2,
                },
                {
                  'id': 'conv_2',
                  'participantOneId': 'emp_2',
                  'participantTwoId': 'seeker_1',
                  'participantOneName': 'Ethio Dev',
                  'participantTwoName': 'Abebe',
                  'unreadCount': 1,
                },
              ],
            }),
            200,
          );
        }),
      );

      final conversations = await repo.getConversations('seeker_1');
      expect(conversations, hasLength(2));
      expect(conversations.first.lastMessage, 'Hello!');
      expect(await repo.getUnreadMessageCount('seeker_1'), 3);
    });

    test('getOrCreateConversation, getMessages, sendMessage, and markRead work',
        () async {
      final repo = MessageRemoteRepository(
        buildClient((request) async {
          if (request.method == 'POST' &&
              request.url.path == '/test/messages/conversations') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'conv_1',
                  'participantOneId': 'emp_1',
                  'participantTwoId': 'seeker_1',
                  'participantOneName': 'Addis Tech',
                  'participantTwoName': 'Abebe',
                  'unreadCount': 0,
                },
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/test/messages/conversations/conv_1/messages') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 'msg_1',
                    'conversationId': 'conv_1',
                    'senderId': 'emp_1',
                    'receiverId': 'seeker_1',
                    'content': 'Interview tomorrow?',
                    'sentAt': '2026-12-28T10:00:00.000Z',
                    'isRead': false,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/test/messages/conversations/conv_1/messages') {
            return http.Response(
              jsonEncode({'success': true, 'data': null}),
              201,
            );
          }
          if (request.method == 'PATCH' &&
              request.url.path == '/test/messages/conversations/conv_1/read') {
            return http.Response(
              jsonEncode({'success': true, 'data': null}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final conversation = await repo.getOrCreateConversation(
        jobId: 'job_1',
        currentUserId: 'emp_1',
        currentUserName: 'Addis Tech',
        otherUserId: 'seeker_1',
        otherUserName: 'Abebe',
      );
      expect(conversation.id, 'conv_1');

      final messages = await repo.getMessages('conv_1');
      expect(messages, hasLength(1));
      expect(messages.first.content, 'Interview tomorrow?');

      await repo.sendMessage(
        Message(
          id: 'msg_2',
          conversationId: 'conv_1',
          senderId: 'seeker_1',
          receiverId: 'emp_1',
          content: 'Yes, 10 AM works.',
          sentAt: DateTime(2026, 12, 28, 10, 5),
        ),
      );
      await repo.markMessagesAsRead('conv_1', 'seeker_1');
    });

    test('failure paths: rejects missing jobId and maps 403/500 ApiException',
        () async {
      final repo = MessageRemoteRepository(
        buildClient((request) async {
          if (request.url.path.endsWith('/messages')) {
            return http.Response(
              jsonEncode({
                'success': false,
                'error': {
                  'code': 'FORBIDDEN',
                  'message': 'Messaging not enabled for this application.',
                },
              }),
              403,
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'error': {'code': 'INTERNAL_ERROR', 'message': 'Server error'},
            }),
            500,
          );
        }),
      );

      await expectLater(
        () => repo.getOrCreateConversation(
          currentUserId: 'emp_1',
          currentUserName: 'Addis Tech',
          otherUserId: 'seeker_1',
          otherUserName: 'Abebe',
        ),
        throwsArgumentError,
      );

      await expectLater(
        () => repo.getMessages('conv_1'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.forbidden),
        ),
      );

      await expectLater(
        () => repo.getConversations('seeker_1'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.server),
        ),
      );
    });
  });
}

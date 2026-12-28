import '../../../../core/network/api_client.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/message.dart';
import '../../domain/repositories/message_repository.dart';

class MessageRemoteRepository implements MessageRepository {
  const MessageRemoteRepository(this._client);
  final ApiClient _client;

  Conversation _conversation(Object? value) {
    final json = Map<String, dynamic>.from(value as Map);
    final last = json['lastMessageAt'] as String?;
    return Conversation(
      id: json['id'] as String,
      participantOneId: json['participantOneId'] as String,
      participantTwoId: json['participantTwoId'] as String,
      participantOneName: json['participantOneName'] as String,
      participantTwoName: json['participantTwoName'] as String,
      lastMessage: json['lastMessage'] as String?,
      lastMessageAt: last == null ? null : DateTime.parse(last),
      unreadCount: json['unreadCount'] as int? ?? 0,
    );
  }

  Message _message(Object? value) {
    final json = Map<String, dynamic>.from(value as Map);
    return Message(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      senderId: json['senderId'] as String,
      receiverId: json['receiverId'] as String,
      content: json['content'] as String,
      sentAt: DateTime.parse(json['sentAt'] as String),
      isRead: json['isRead'] == true,
    );
  }

  String _path(String id) =>
      'messages/conversations/${Uri.encodeComponent(id)}';

  @override
  Future<Conversation> getOrCreateConversation({
    String? jobId,
    required String currentUserId,
    required String currentUserName,
    required String otherUserId,
    required String otherUserName,
  }) async {
    if (jobId == null) throw ArgumentError('A job ID is required.');
    final response = await _client.post<Conversation>(
      'messages/conversations',
      body: {'jobId': jobId},
      decode: _conversation,
    );
    return response.data;
  }

  @override
  Future<List<Conversation>> getConversations(String userId) async {
    final response = await _client.get<List<Conversation>>(
      'messages/conversations',
      decode: (json) => (json as List).map(_conversation).toList(),
    );
    return response.data;
  }

  @override
  Future<List<Message>> getMessages(String conversationId) async {
    final response = await _client.get<List<Message>>(
      '${_path(conversationId)}/messages',
      decode: (json) => (json as List).map(_message).toList(),
    );
    return response.data;
  }

  @override
  Future<void> sendMessage(Message message) async {
    await _client.post<Object?>(
      '${_path(message.conversationId)}/messages',
      body: {'content': message.content},
    );
  }

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {
    await _client.patch<Object?>('${_path(conversationId)}/read');
  }

  @override
  Future<int> getUnreadMessageCount(String userId) async {
    final conversations = await getConversations(userId);
    return conversations.fold<int>(0, (sum, item) => sum + item.unreadCount);
  }
}

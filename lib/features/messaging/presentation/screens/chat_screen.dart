import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/api_exception.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/message.dart';
import '../providers/message_provider.dart';

/// Router-compatible entry point: looks up the conversation by [conversationId]
/// and delegates to [ChatScreen] once loaded.
class ChatLoadingScreen extends ConsumerWidget {
  const ChatLoadingScreen({
    required this.conversationId,
    required this.currentUserId,
    super.key,
  });

  final String conversationId;
  final String currentUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversationsAsync = ref.watch(conversationsProvider(currentUserId));

    return conversationsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: Center(child: Text('Could not load conversation: $e')),
      ),
      data: (conversations) {
        final conversation =
            conversations.where((c) => c.id == conversationId).firstOrNull;
        if (conversation == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Chat')),
            body:
                const Center(child: Text('This conversation is unavailable.')),
          );
        }
        return ChatScreen(
          conversation: conversation,
          currentUserId: currentUserId,
        );
      },
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    required this.conversation,
    required this.currentUserId,
    super.key,
  });

  final Conversation conversation;
  final String currentUserId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;
  bool _refreshing = false;
  Timer? _refreshTimer;

  String get _otherParticipantName {
    final conversation = widget.conversation;

    return conversation.participantOneId == widget.currentUserId
        ? conversation.participantTwoName
        : conversation.participantOneName;
  }

  @override
  void initState() {
    super.initState();
    _refreshTimer =
        Timer.periodic(const Duration(seconds: 10), (_) => _refreshMessages());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markMessagesAsRead();
    });
  }

  Future<void> _refreshMessages() async {
    if (!mounted || _refreshing) return;
    _refreshing = true;
    try {
      final provider = conversationMessagesProvider(widget.conversation.id);
      ref.invalidate(provider);
      await ref.read(provider.future);
      if (mounted) await _markMessagesAsRead();
    } catch (_) {
      // The message view shows connection and permission errors.
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _markMessagesAsRead() async {
    final repository = ref.read(messageActionsProvider);

    try {
      await repository.markMessagesAsRead(
        widget.conversation.id,
        widget.currentUserId,
      );

      if (!mounted) return;

      ref.invalidate(
        conversationMessagesProvider(widget.conversation.id),
      );
      ref.invalidate(
        unreadMessageCountProvider(widget.currentUserId),
      );
    } catch (_) {
      // Keep the chat available if marking messages as read fails.
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();

    if (content.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
    });

    final isParticipantOne =
        widget.conversation.participantOneId == widget.currentUserId;

    final receiverId = isParticipantOne
        ? widget.conversation.participantTwoId
        : widget.conversation.participantOneId;

    final message = Message(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      conversationId: widget.conversation.id,
      senderId: widget.currentUserId,
      receiverId: receiverId,
      content: content,
      sentAt: DateTime.now(),
    );

    try {
      await ref.read(messageActionsProvider).sendMessage(message);

      if (!mounted) return;

      _messageController.clear();

      ref.invalidate(
        conversationMessagesProvider(widget.conversation.id),
      );
      ref.invalidate(
        conversationsProvider(widget.currentUserId),
      );

      await ref.read(
        conversationMessagesProvider(widget.conversation.id).future,
      );

      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not send message: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(
      conversationMessagesProvider(widget.conversation.id),
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(_otherParticipantName.trim().isEmpty
                  ? '?'
                  : _otherParticipantName.trim()[0].toUpperCase()),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(_otherParticipantName,
                    overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _ChatWallpaper(
                child: messagesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error is ApiException &&
                            error.type == ApiErrorType.forbidden
                        ? 'Messaging is disabled for this application.'
                        : 'Could not load messages.'),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(
                          conversationMessagesProvider(
                            widget.conversation.id,
                          ),
                        );
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
              data: (messages) {
                if (messages.isEmpty) {
                  return const Center(
                    child: Text('Start your conversation.'),
                  );
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];

                    final date = message.sentAt.toLocal();
                    final previous = index == 0
                        ? null
                        : messages[index - 1].sentAt.toLocal();
                    final showDate = previous == null ||
                        !DateUtils.isSameDay(date, previous);
                    return Column(
                      children: [
                        if (showDate) _ChatDateLabel(date: date),
                        _MessageBubble(
                          message: message,
                          isMine: message.senderId == widget.currentUserId,
                        ),
                      ],
                    );
                  },
                );
              },
            )),
          ),
          if (!(messagesAsync.error is ApiException &&
              (messagesAsync.error as ApiException).type ==
                  ApiErrorType.forbidden))
            _MessageInput(
              controller: _messageController,
              isSending: _isSending,
              onSend: _sendMessage,
            ),
        ],
      ),
    );
  }
}

class _ChatWallpaper extends StatelessWidget {
  const _ChatWallpaper({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff18232b) : const Color(0xffe5eedc),
      child: CustomPaint(
        painter: _ChatPatternPainter(dark: dark),
        child: child,
      ),
    );
  }
}

class _ChatPatternPainter extends CustomPainter {
  const _ChatPatternPainter({required this.dark});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (dark ? Colors.white : const Color(0xff668758))
          .withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var y = 20.0, row = 0; y < size.height; y += 64, row++) {
      for (var x = row.isEven ? 18.0 : 46.0; x < size.width; x += 68) {
        canvas.save();
        canvas.translate(x, y);
        if (row.isEven) {
          final plane = Path()
            ..moveTo(-8, 2)
            ..lineTo(9, -7)
            ..lineTo(3, 8)
            ..lineTo(-1, 3)
            ..close()
            ..moveTo(-1, 3)
            ..lineTo(9, -7);
          canvas.drawPath(plane, paint);
        } else {
          canvas.drawCircle(Offset.zero, 6, paint);
          canvas.drawLine(const Offset(-3, 8), const Offset(3, -8), paint);
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChatPatternPainter oldDelegate) =>
      dark != oldDelegate.dark;
}

class _ChatDateLabel extends StatelessWidget {
  const _ChatDateLabel({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.isSameDay(date, DateTime.now());
    return Container(
      margin: const EdgeInsets.only(bottom: 12, top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xff57765c).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        today
            ? 'Today'
            : MaterialLocalizations.of(context).formatMediumDate(date),
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});
  final Message message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = dark
        ? (isMine ? const Color(0xff285f49) : const Color(0xff293943))
        : (isMine ? const Color(0xffd6f4bf) : Colors.white);
    final foreground = dark ? Colors.white : const Color(0xff203126);
    final date = message.sentAt.toLocal();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final time =
        '$hour:${date.minute.toString().padLeft(2, '0')} ${date.hour >= 12 ? 'PM' : 'AM'}';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x18000000), blurRadius: 2, offset: Offset(0, 1))
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(message.content,
                  style: TextStyle(color: foreground, fontSize: 16)),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(time,
                      style: TextStyle(
                          color: foreground.withValues(alpha: 0.65),
                          fontSize: 10)),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(message.isRead ? Icons.done_all : Icons.done,
                        size: 15,
                        color: message.isRead
                            ? const Color(0xff2798ce)
                            : foreground.withValues(alpha: 0.65)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageInput extends StatelessWidget {
  const _MessageInput({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (_) {
                  if (!isSending) onSend();
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Send message',
              onPressed: isSending ? null : onSend,
              icon: isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}

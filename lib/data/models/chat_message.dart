class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.requestId,
    required this.senderId,
    required this.senderName,
    required this.messageText,
    required this.sentAt,
  });

  final String id;
  final String requestId;
  final String senderId;
  final String senderName;
  final String messageText;
  final DateTime sentAt;
}

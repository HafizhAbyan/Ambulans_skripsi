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

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      requestId: json['request_id'] as String,
      senderId: json['sender_id'] as String,
      senderName: json['sender_name'] as String,
      messageText: json['message_text'] as String,
      sentAt: DateTime.parse(json['sent_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'request_id': requestId,
      'sender_id': senderId,
      'sender_name': senderName,
      'message_text': messageText,
      'sent_at': sentAt.toUtc().toIso8601String(),
    };
  }
}

import '../datasources/mock_data_source.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';

/// Contract for per-request chat between Nurse and Driver.
abstract class ChatRepository {
  Future<List<ChatMessage>> getMessages(String requestId);

  Future<Map<String, ChatMessage>> getLatestMessages(List<String> requestIds);

  Future<ChatMessage> sendMessage({
    required String requestId,
    required AppUser sender,
    required String messageText,
  });
}

class MockChatRepository implements ChatRepository {
  MockChatRepository({required this.dataSource});

  final MockDataSource dataSource;

  @override
  Future<List<ChatMessage>> getMessages(String requestId) async {
    final filtered = dataSource.messages
        .where((message) => message.requestId == requestId)
        .toList()
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
    return filtered;
  }

  @override
  Future<Map<String, ChatMessage>> getLatestMessages(
    List<String> requestIds,
  ) async {
    final targetIds = requestIds.toSet();
    final latestByRequest = <String, ChatMessage>{};

    for (final message in dataSource.messages) {
      if (!targetIds.contains(message.requestId)) continue;
      final existing = latestByRequest[message.requestId];
      if (existing == null || message.sentAt.isAfter(existing.sentAt)) {
        latestByRequest[message.requestId] = message;
      }
    }

    return latestByRequest;
  }

  @override
  Future<ChatMessage> sendMessage({
    required String requestId,
    required AppUser sender,
    required String messageText,
  }) async {
    final trimmedText = messageText.trim();
    if (trimmedText.isEmpty) {
      throw ArgumentError('Pesan tidak boleh kosong.');
    }

    final request = dataSource.requests.where((r) => r.id == requestId).firstOrNull;
    if (request == null) {
      throw StateError('Pesanan tidak ditemukan.');
    }
    if (!request.status.isChatOpen) {
      throw StateError(
        'Chat hanya dapat digunakan saat supir sedang ditugaskan pada pesanan aktif.',
      );
    }

    var nextNumber = dataSource.messages.length + 1;
    while (dataSource.messages.any((m) => m.id == 'msg-$nextNumber')) {
      nextNumber++;
    }

    final message = ChatMessage(
      id: 'msg-$nextNumber',
      requestId: requestId,
      senderId: sender.id,
      senderName: sender.fullName,
      messageText: trimmedText,
      sentAt: DateTime.now(),
    );

    dataSource.messages.add(message);
    return message;
  }
}

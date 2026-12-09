import '../../core/constants/app_enums.dart';
import '../datasources/supabase_data_source.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import 'chat_repository.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository({required this.dataSource});

  final SupabaseDataSource dataSource;

  @override
  Future<List<ChatMessage>> getMessages(String requestId) async {
    final rows = await dataSource.client
        .from('chat_messages')
        .select()
        .eq('request_id', requestId)
        .order('sent_at', ascending: true);

    return (rows as List<dynamic>)
        .map(
          (row) => ChatMessage.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<Map<String, ChatMessage>> getLatestMessages(
    List<String> requestIds,
  ) async {
    if (requestIds.isEmpty) return const {};

    final rows = await dataSource.client
        .from('chat_messages')
        .select()
        .inFilter('request_id', requestIds)
        .order('sent_at', ascending: false);

    final latestByRequest = <String, ChatMessage>{};
    for (final rawRow in rows as List<dynamic>) {
      final message =
          ChatMessage.fromJson(Map<String, dynamic>.from(rawRow as Map));
      latestByRequest.putIfAbsent(message.requestId, () => message);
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

    final requestRow = await dataSource.client
        .from('ambulance_requests')
        .select('id, status')
        .eq('id', requestId)
        .maybeSingle();

    if (requestRow == null) {
      throw StateError('Pesanan tidak ditemukan.');
    }

    final status =
        RequestStatus.fromApiValue(requestRow['status'] as String);
    if (!status.isChatOpen) {
      throw StateError(
        'Chat hanya dapat digunakan saat supir sedang ditugaskan pada pesanan aktif.',
      );
    }

    final now = DateTime.now();
    final message = ChatMessage(
      id: 'msg-${now.microsecondsSinceEpoch}',
      requestId: requestId,
      senderId: sender.id,
      senderName: sender.fullName,
      messageText: trimmedText,
      sentAt: now,
    );

    final inserted = await dataSource.client
        .from('chat_messages')
        .insert(message.toJson())
        .select()
        .single();

    return ChatMessage.fromJson(Map<String, dynamic>.from(inserted));
  }
}

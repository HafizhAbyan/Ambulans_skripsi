import 'package:flutter/foundation.dart';

import '../../data/models/app_user.dart';
import '../../data/models/chat_message.dart';
import '../../data/repositories/chat_repository.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({required this.chatRepository});

  final ChatRepository chatRepository;

  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  bool get isLoading => _isLoading;

  bool get isSending => _isSending;

  String? get errorMessage => _errorMessage;

  Future<void> loadMessages(String requestId, {bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _messages = await chatRepository.getMessages(requestId);
      if (silent) _errorMessage = null;
    } catch (e) {
      if (!silent) {
        _errorMessage = 'Gagal memuat riwayat pesan: $e';
      }
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<bool> sendMessage({
    required String requestId,
    required AppUser sender,
    required String messageText,
  }) async {
    final trimmed = messageText.trim();
    if (trimmed.isEmpty) return false;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await chatRepository.sendMessage(
        requestId: requestId,
        sender: sender,
        messageText: trimmed,
      );
      _messages = await chatRepository.getMessages(requestId);
      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Gagal mengirim pesan: $e';
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}

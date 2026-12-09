import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/demo_control_service.dart';
import '../../core/constants/app_enums.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/status_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/ambulance_request.dart';
import '../../data/models/app_user.dart';
import '../../data/models/chat_message.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/request_repository.dart';
import '../auth/auth_provider.dart';
import 'chat_provider.dart';

class RequestChatScreen extends StatelessWidget {
  const RequestChatScreen({
    super.key,
    required this.request,
    this.counterpartLabel,
  });

  final AmbulanceRequest request;
  final String? counterpartLabel;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ChatProvider>(
      create: (context) => ChatProvider(
        chatRepository: context.read<ChatRepository>(),
      )..loadMessages(request.id),
      child: _RequestChatView(
        request: request,
        counterpartLabel: counterpartLabel,
      ),
    );
  }
}

class _RequestChatView extends StatefulWidget {
  const _RequestChatView({
    required this.request,
    this.counterpartLabel,
  });

  final AmbulanceRequest request;
  final String? counterpartLabel;

  @override
  State<_RequestChatView> createState() => _RequestChatViewState();
}

class _RequestChatViewState extends State<_RequestChatView> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  StreamSubscription<String>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _realtimeSubscription =
          context.read<DemoControlService>().tableChanges.listen((table) {
        if (!mounted) return;
        if (table == 'chat_messages') {
          context.read<ChatProvider>().loadMessages(
                widget.request.id,
                silent: true,
              );
        }
      });
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _resolveCounterpart(BuildContext context, AppUser? currentUser) {
    if (widget.counterpartLabel != null &&
        widget.counterpartLabel!.trim().isNotEmpty) {
      return widget.counterpartLabel!.trim();
    }
    final requestRepo = context.read<RequestRepository>();
    if (currentUser?.role == UserRole.nurse) {
      final driver = requestRepo.findUserById(widget.request.driverId);
      return driver?.fullName ?? 'Supir Ambulans';
    }
    final ward = requestRepo.findWardById(widget.request.wardId);
    final nurse = requestRepo.findUserById(widget.request.nurseId);
    if (ward != null && nurse != null) {
      return '${ward.name} (${nurse.fullName})';
    }
    return ward?.displayName ?? nurse?.fullName ?? 'Perawat Kamar';
  }

  Future<void> _handleSend(AppUser? currentUser) async {
    if (currentUser == null) return;
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final provider = context.read<ChatProvider>();
    final sent = await provider.sendMessage(
      requestId: widget.request.id,
      sender: currentUser,
      messageText: text,
    );
    if (!mounted) return;

    if (sent) {
      _messageController.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthProvider>().currentUser;
    final chatProvider = context.watch<ChatProvider>();
    final theme = Theme.of(context);
    final isChatOpen = widget.request.status.isChatOpen;
    final counterpart = _resolveCounterpart(context, currentUser);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Chat Pesanan'),
            Text(
              widget.request.requestCode,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppTheme.subtleBorder),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        counterpart,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isChatOpen ? 'Chat Aktif' : 'Arsip (Read-Only)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isChatOpen
                              ? theme.colorScheme.primary
                              : Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: widget.request.status),
              ],
            ),
          ),
          Expanded(
            child: chatProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : chatProvider.messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Belum ada percakapan pada pesanan ini.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: chatProvider.messages.length,
                        itemBuilder: (context, index) {
                          final message = chatProvider.messages[index];
                          final isMine =
                              currentUser != null &&
                              message.senderId == currentUser.id;
                          return _ChatBubble(
                            message: message,
                            isMine: isMine,
                          );
                        },
                      ),
          ),
          if (isChatOpen)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: AppTheme.subtleBorder),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        textInputAction: TextInputAction.send,
                        minLines: 1,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Tulis pesan koordinasi...',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: (_) => _handleSend(currentUser),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Kirim pesan',
                      onPressed: chatProvider.isSending
                          ? null
                          : () => _handleSend(currentUser),
                      icon: chatProvider.isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  border: Border(
                    top: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Chat bersifat arsip (read-only) karena pesanan sudah tidak aktif.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.isMine,
  });

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bubbleColor = isMine
        ? theme.colorScheme.primary
        : Colors.white;
    final textColor = isMine ? Colors.white : Colors.black87;
    final timeColor = isMine ? Colors.white70 : Colors.grey.shade600;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(isMine ? 14 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 14),
            ),
            border: isMine ? null : Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment:
                isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMine) ...[
                Text(
                  message.senderName,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                message.messageText,
                style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormatter.formatTime(message.sentAt),
                style: theme.textTheme.labelSmall?.copyWith(color: timeColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

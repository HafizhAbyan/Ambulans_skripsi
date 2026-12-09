import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../data/models/ambulance_request.dart';
import '../nurse_request_provider.dart';

enum _ChatListFilter {
  all,
  active,
  archive;

  String get label => switch (this) {
        _ChatListFilter.all => 'Semua',
        _ChatListFilter.active => 'Aktif',
        _ChatListFilter.archive => 'Arsip',
      };
}

class NurseChatListTab extends StatefulWidget {
  const NurseChatListTab({
    super.key,
    required this.onRefresh,
    required this.onOpenChat,
  });

  final Future<void> Function() onRefresh;
  final void Function(AmbulanceRequest, String?) onOpenChat;

  @override
  State<NurseChatListTab> createState() => _NurseChatListTabState();
}

class _NurseChatListTabState extends State<NurseChatListTab> {
  _ChatListFilter _filter = _ChatListFilter.all;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NurseRequestProvider>();
    final theme = Theme.of(context);

    final filteredChats = provider.chatRequests.where((request) {
      return switch (_filter) {
        _ChatListFilter.all => true,
        _ChatListFilter.active => request.status.isChatOpen,
        _ChatListFilter.archive => !request.status.isChatOpen,
      };
    }).toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesan Supir'),
      ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final option in _ChatListFilter.values) ...[
                    ChoiceChip(
                      label: Text(option.label),
                      selected: _filter == option,
                      onSelected: (_) => setState(() => _filter = option),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filteredChats.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 40,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada percakapan pada filter "${_filter.label}".',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final request in filteredChats)
                _ChatThreadCard(
                  request: request,
                  driverName:
                      provider.findUserById(request.driverId)?.fullName ??
                      'Supir Ambulans',
                  previewText:
                      provider.latestMessageFor(request.id)?.messageText ??
                      'Belum ada pesan. Ketuk untuk memulai percakapan.',
                  lastSentAt: provider.latestMessageFor(request.id)?.sentAt,
                  onTap: () => widget.onOpenChat(
                    request,
                    provider.findUserById(request.driverId)?.fullName,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ChatThreadCard extends StatelessWidget {
  const _ChatThreadCard({
    required this.request,
    required this.driverName,
    required this.previewText,
    required this.lastSentAt,
    required this.onTap,
  });

  final AmbulanceRequest request;
  final String driverName;
  final String previewText;
  final DateTime? lastSentAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = request.status.isChatOpen;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: isOpen
                    ? theme.colorScheme.primaryContainer
                    : const Color(0xFFF1F5F9),
                foregroundColor: isOpen
                    ? theme.colorScheme.primary
                    : const Color(0xFF475569),
                child: Icon(
                  isOpen ? Icons.directions_car_outlined : Icons.lock_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            driverName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (lastSentAt != null)
                          Text(
                            DateFormatter.formatTime(lastSentAt!),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          request.requestCode,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isOpen
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isOpen ? 'Chat Aktif' : 'Arsip',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isOpen
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      previewText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

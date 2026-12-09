import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../data/models/ambulance_request.dart';
import '../driver_task_provider.dart';

enum _DriverChatListFilter {
  all,
  active,
  archive;

  String get label => switch (this) {
        _DriverChatListFilter.all => 'Semua',
        _DriverChatListFilter.active => 'Aktif',
        _DriverChatListFilter.archive => 'Arsip',
      };
}

class DriverChatListTab extends StatefulWidget {
  const DriverChatListTab({
    super.key,
    required this.onRefresh,
    required this.onOpenChat,
  });

  final Future<void> Function() onRefresh;
  final void Function(AmbulanceRequest, String?) onOpenChat;

  @override
  State<DriverChatListTab> createState() => _DriverChatListTabState();
}

class _DriverChatListTabState extends State<DriverChatListTab> {
  _DriverChatListFilter _filter = _DriverChatListFilter.all;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverTaskProvider>();
    final theme = Theme.of(context);

    final filteredChats = provider.chatTasks.where((request) {
      return switch (_filter) {
        _DriverChatListFilter.all => true,
        _DriverChatListFilter.active => request.status.isChatOpen,
        _DriverChatListFilter.archive => !request.status.isChatOpen,
      };
    }).toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesan Perawat'),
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
                  for (final option in _DriverChatListFilter.values) ...[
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
                _buildThreadCard(provider, request),
          ],
        ),
      ),
    );
  }

  Widget _buildThreadCard(
    DriverTaskProvider provider,
    AmbulanceRequest request,
  ) {
    final ward = provider.findWardById(request.wardId);
    final nurse = provider.findUserById(request.nurseId);
    final titleLabel = ward != null && nurse != null
        ? '${ward.name} • ${nurse.fullName}'
        : (ward?.displayName ?? nurse?.fullName ?? 'Perawat Kamar');
    final counterpartLabel = ward != null && nurse != null
        ? '${ward.name} (${nurse.fullName})'
        : titleLabel;

    final latest = provider.latestMessageFor(request.id);

    return _DriverChatThreadCard(
      request: request,
      counterpartTitle: titleLabel,
      previewText:
          latest?.messageText ?? 'Belum ada pesan. Ketuk untuk koordinasi.',
      lastSentAt: latest?.sentAt,
      onTap: () => widget.onOpenChat(request, counterpartLabel),
    );
  }
}

class _DriverChatThreadCard extends StatelessWidget {
  const _DriverChatThreadCard({
    required this.request,
    required this.counterpartTitle,
    required this.previewText,
    required this.lastSentAt,
    required this.onTap,
  });

  final AmbulanceRequest request;
  final String counterpartTitle;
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
                  isOpen ? Icons.medical_services_outlined : Icons.lock_outline,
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
                            counterpartTitle,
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

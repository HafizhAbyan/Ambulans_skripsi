import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/status_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/maps_launcher.dart';
import '../../../data/models/ambulance_request.dart';
import '../auth/auth_provider.dart';
import '../chat/request_chat_screen.dart';
import 'nurse_request_provider.dart';

class NurseRequestDetailScreen extends StatelessWidget {
  const NurseRequestDetailScreen({
    super.key,
    required this.requestId,
  });

  final String requestId;

  Future<void> _openMaps(BuildContext context, AmbulanceRequest request) async {
    final opened = await MapsLauncher.openNavigation(
      referUrl: request.mapsReferUrl,
      destinationAddress: request.destinationAddress,
    );
    if (!context.mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka aplikasi peta di perangkat ini.'),
        ),
      );
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    AmbulanceRequest request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Batalkan Permintaan?'),
          content: Text(
            'Permintaan ${request.requestCode} akan dibatalkan dan tidak diproses oleh Admin.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Tidak'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final wardId = context.read<AuthProvider>().currentUser?.wardId;
    if (wardId == null) return;

    final provider = context.read<NurseRequestProvider>();
    final success = await provider.cancelRequest(
      requestId: request.id,
      wardId: wardId,
    );
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Permintaan ${request.requestCode} berhasil dibatalkan.'
              : (provider.errorMessage ?? 'Gagal membatalkan permintaan.'),
        ),
      ),
    );
  }

  void _openChat(BuildContext context, AmbulanceRequest request, String? driverName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RequestChatScreen(
          request: request,
          counterpartLabel: driverName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NurseRequestProvider>();
    final request = provider.findLoadedRequestById(requestId);
    final theme = Theme.of(context);

    if (request == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Permintaan')),
        body: const Center(
          child: Text('Data permintaan ambulans tidak ditemukan.'),
        ),
      );
    }

    final ward = provider.findWardById(request.wardId);
    final driver = provider.findUserById(request.driverId);
    final unit = provider.findUnitById(request.unitId);

    return Scaffold(
      appBar: AppBar(
        title: Text(request.requestCode),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            request.requestCode,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        StatusBadge(status: request.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Dibuat: ${DateFormatter.formatDateTime(request.createdAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade700,
                      ),
                    ),
                    if (request.aiRecommendation != null) ...[
                      const SizedBox(height: 10),
                      PriorityBadge(
                        priority: request.aiRecommendation!.priorityLevel,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _StatusProgressCard(request: request),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Permintaan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: 'Kategori Layanan',
                      value: request.serviceCategory.label,
                    ),
                    _DetailRow(
                      label: 'Kamar / Bangsal Asal',
                      value: ward?.displayName ?? request.wardId,
                    ),
                    _DetailRow(
                      label: 'Kode Referensi Pasien',
                      value: request.patientRefCode,
                    ),
                    _DetailRow(
                      label: 'Alamat Tujuan',
                      value: request.destinationAddress,
                    ),
                    _DetailRow(
                      label: 'Catatan Kondisi',
                      value: request.notes.trim().isNotEmpty
                          ? request.notes
                          : 'Tidak ada catatan tambahan.',
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _openMaps(context, request),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Buka Peta Tujuan'),
                    ),
                  ],
                ),
              ),
            ),
            if (driver != null || unit != null || request.completionNotes != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informasi Penugasan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (driver != null)
                        _DetailRow(
                          label: 'Supir Bertugas',
                          value: driver.fullName,
                        ),
                      if (unit != null)
                        _DetailRow(
                          label: 'Unit Ambulans',
                          value:
                              '${unit.plateNumber} - ${unit.vehicleType.label}',
                        ),
                      if (request.assignedAt != null)
                        _DetailRow(
                          label: 'Waktu Penugasan',
                          value: DateFormatter.formatDateTime(
                            request.assignedAt!,
                          ),
                        ),
                      if (request.completedAt != null)
                        _DetailRow(
                          label: 'Waktu Selesai',
                          value: DateFormatter.formatDateTime(
                            request.completedAt!,
                          ),
                        ),
                      if (request.completionNotes != null &&
                          request.completionNotes!.trim().isNotEmpty)
                        _DetailRow(
                          label: 'Catatan Penyelesaian',
                          value: request.completionNotes!,
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _NurseActionSection(
              request: request,
              isSubmitting: provider.isSubmitting,
              onCancelTap: () => _confirmCancel(context, request),
              onChatTap: () => _openChat(context, request, driver?.fullName),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusProgressCard extends StatelessWidget {
  const _StatusProgressCard({required this.request});

  final AmbulanceRequest request;

  static const List<RequestStatus> _normalSteps = [
    RequestStatus.pending,
    RequestStatus.assigned,
    RequestStatus.onPickup,
    RequestStatus.inTransit,
    RequestStatus.completed,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (request.status == RequestStatus.rejected) {
      return Card(
        color: const Color(0xFFFEF2F2),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.cancel_outlined, color: Color(0xFFB91C1C)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Permintaan Ditolak oleh Admin',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: const Color(0xFFB91C1C),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.rejectionReason?.trim().isNotEmpty == true
                          ? request.rejectionReason!
                          : 'Tidak ada alasan penolakan yang dicatat.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF7F1D1D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (request.status == RequestStatus.cancelled) {
      return Card(
        color: const Color(0xFFF8FAFC),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.block_outlined, color: Color(0xFF475569)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Permintaan Dibatalkan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: const Color(0xFF334155),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Permintaan ini telah dibatalkan oleh perawat bangsal sebelum penugasan.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currentStepIndex = _normalSteps.indexOf(request.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progres Operasional',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _normalSteps.length; i++)
              _StepRow(
                stepStatus: _normalSteps[i],
                isCompleted: i < currentStepIndex ||
                    (i == currentStepIndex &&
                        request.status == RequestStatus.completed),
                isCurrent: i == currentStepIndex &&
                    request.status != RequestStatus.completed,
                isLast: i == _normalSteps.length - 1,
                timestamp: _timestampForStep(_normalSteps[i]),
              ),
          ],
        ),
      ),
    );
  }

  DateTime? _timestampForStep(RequestStatus step) {
    return switch (step) {
      RequestStatus.pending => request.createdAt,
      RequestStatus.assigned => request.assignedAt,
      RequestStatus.completed => request.completedAt,
      _ => null,
    };
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.stepStatus,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLast,
    this.timestamp,
  });

  final RequestStatus stepStatus;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLast;
  final DateTime? timestamp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color indicatorColor;
    if (isCompleted) {
      indicatorColor = const Color(0xFF15803D);
    } else if (isCurrent) {
      indicatorColor = theme.colorScheme.primary;
    } else {
      indicatorColor = Colors.grey.shade300;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: (isCompleted || isCurrent)
                      ? indicatorColor
                      : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: indicatorColor, width: 2),
                ),
                child: isCompleted
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : (isCurrent
                        ? const Icon(
                            Icons.circle,
                            size: 8,
                            color: Colors.white,
                          )
                        : null),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted
                        ? const Color(0xFF15803D)
                        : Colors.grey.shade300,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stepStatus.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: (isCompleted || isCurrent)
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: (isCompleted || isCurrent)
                          ? Colors.black87
                          : Colors.grey.shade600,
                    ),
                  ),
                  if (timestamp != null)
                    Text(
                      DateFormatter.formatDateTime(timestamp!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _NurseActionSection extends StatelessWidget {
  const _NurseActionSection({
    required this.request,
    required this.isSubmitting,
    required this.onCancelTap,
    required this.onChatTap,
  });

  final AmbulanceRequest request;
  final bool isSubmitting;
  final VoidCallback onCancelTap;
  final VoidCallback onChatTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (request.status == RequestStatus.pending) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: isSubmitting ? null : onCancelTap,
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error),
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Batalkan Permintaan'),
          ),
          const SizedBox(height: 10),
          Text(
            'Fitur chat dengan supir akan aktif setelah Admin menugaskan supir.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      );
    }

    if (request.status.isChatOpen) {
      return FilledButton.icon(
        onPressed: onChatTap,
        icon: const Icon(Icons.chat_outlined),
        label: const Text('Chat dengan Supir'),
      );
    }

    if (request.driverId != null) {
      return OutlinedButton.icon(
        onPressed: onChatTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
        ),
        icon: const Icon(Icons.history_outlined),
        label: const Text('Lihat Arsip Chat'),
      );
    }

    return Text(
      'Fitur chat dengan supir akan aktif setelah Admin menugaskan supir.',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: Colors.grey.shade600,
      ),
    );
  }
}

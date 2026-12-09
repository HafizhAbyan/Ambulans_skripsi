import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/status_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/maps_launcher.dart';
import '../../../data/models/ambulance_request.dart';
import '../auth/auth_provider.dart';
import '../chat/request_chat_screen.dart';
import 'driver_task_provider.dart';

class DriverTaskDetailScreen extends StatelessWidget {
  const DriverTaskDetailScreen({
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

  Future<void> _openChat(
    BuildContext context,
    AmbulanceRequest request,
    String? counterpartLabel,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RequestChatScreen(
          request: request,
          counterpartLabel: counterpartLabel,
        ),
      ),
    );
    if (!context.mounted) return;
    await context.read<DriverTaskProvider>().refreshChatPreviews();
  }

  Future<void> _confirmStepTransition(
    BuildContext context, {
    required AmbulanceRequest request,
    required RequestStatus nextStatus,
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final driverId = context.read<AuthProvider>().currentUser?.id;
    if (driverId == null) return;

    final provider = context.read<DriverTaskProvider>();
    final success = await provider.advanceTaskStatus(
      requestId: request.id,
      driverId: driverId,
      nextStatus: nextStatus,
    );
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Status tugas ${request.requestCode} diperbarui ke "${nextStatus.label}".'
              : (provider.errorMessage ?? 'Gagal memperbarui status tugas.'),
        ),
      ),
    );
  }

  Future<void> _showCompletionDialog(
    BuildContext context,
    AmbulanceRequest request,
  ) async {
    final notes = await showDialog<String>(
      context: context,
      builder: (_) => _CompletionNotesDialog(requestCode: request.requestCode),
    );
    if (notes == null || !context.mounted) return;

    final driverId = context.read<AuthProvider>().currentUser?.id;
    if (driverId == null) return;

    final provider = context.read<DriverTaskProvider>();
    final success = await provider.advanceTaskStatus(
      requestId: request.id,
      driverId: driverId,
      nextStatus: RequestStatus.completed,
      completionNotes: notes,
    );
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Tugas ${request.requestCode} selesai. Unit ambulans kembali tersedia.'
              : (provider.errorMessage ?? 'Gagal menyelesaikan tugas.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverTaskProvider>();
    final request = provider.findLoadedTaskById(requestId);
    final theme = Theme.of(context);

    if (request == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Tugas')),
        body: const Center(
          child: Text('Data tugas ambulans tidak ditemukan.'),
        ),
      );
    }

    final ward = provider.findWardById(request.wardId);
    final nurse = provider.findUserById(request.nurseId);
    final unit = provider.findUnitById(request.unitId);
    final counterpartLabel = ward != null && nurse != null
        ? '${ward.name} (${nurse.fullName})'
        : (ward?.displayName ?? nurse?.fullName);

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
                    if (request.assignedAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Ditugaskan: ${DateFormatter.formatDateTime(request.assignedAt!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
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
            _DriverProgressCard(request: request),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Tugas & Lokasi',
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
                      label: 'Perawat Penanggung Jawab',
                      value: nurse?.fullName ?? request.nurseId,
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
                      label: const Text('Buka Navigasi Google Maps'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Unit & Penyelesaian',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: 'Unit Ambulans',
                      value: unit != null
                          ? '${unit.plateNumber} - ${unit.vehicleType.label}'
                          : (request.unitId ?? '-'),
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
            const SizedBox(height: 16),
            _DriverActionSection(
              request: request,
              isSubmitting: provider.isSubmitting,
              onStartPickup: () => _confirmStepTransition(
                context,
                request: request,
                nextStatus: RequestStatus.onPickup,
                title: 'Mulai Menuju Penjemputan?',
                message:
                    'Status ${request.requestCode} akan diperbarui menjadi "Menuju Penjemputan".',
                confirmLabel: 'Ya, Berangkat',
              ),
              onStartTransit: () => _confirmStepTransition(
                context,
                request: request,
                nextStatus: RequestStatus.inTransit,
                title: 'Mulai Perjalanan ke Tujuan?',
                message:
                    'Pastikan pasien sudah berada di unit ambulans. Status akan diperbarui menjadi "Dalam Perjalanan".',
                confirmLabel: 'Ya, Mulai Perjalanan',
              ),
              onCompleteTask: () => _showCompletionDialog(context, request),
              onChatTap: () => _openChat(context, request, counterpartLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverProgressCard extends StatelessWidget {
  const _DriverProgressCard({required this.request});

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

class _DriverActionSection extends StatelessWidget {
  const _DriverActionSection({
    required this.request,
    required this.isSubmitting,
    required this.onStartPickup,
    required this.onStartTransit,
    required this.onCompleteTask,
    required this.onChatTap,
  });

  final AmbulanceRequest request;
  final bool isSubmitting;
  final VoidCallback onStartPickup;
  final VoidCallback onStartTransit;
  final VoidCallback onCompleteTask;
  final VoidCallback onChatTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (request.status == RequestStatus.assigned) ...[
          FilledButton.icon(
            onPressed: isSubmitting ? null : onStartPickup,
            icon: const Icon(Icons.directions_car_outlined),
            label: const Text('Mulai Menuju Penjemputan'),
          ),
          const SizedBox(height: 10),
        ] else if (request.status == RequestStatus.onPickup) ...[
          FilledButton.icon(
            onPressed: isSubmitting ? null : onStartTransit,
            icon: const Icon(Icons.local_shipping_outlined),
            label: const Text('Mulai Perjalanan ke Tujuan'),
          ),
          const SizedBox(height: 10),
        ] else if (request.status == RequestStatus.inTransit) ...[
          FilledButton.icon(
            onPressed: isSubmitting ? null : onCompleteTask,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Selesaikan Tugas'),
          ),
          const SizedBox(height: 10),
        ],
        if (request.status.isChatOpen)
          OutlinedButton.icon(
            onPressed: onChatTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Chat dengan Perawat'),
          )
        else if (request.status == RequestStatus.completed)
          OutlinedButton.icon(
            onPressed: onChatTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.history_outlined),
            label: const Text('Lihat Arsip Chat'),
          ),
      ],
    );
  }
}

class _CompletionNotesDialog extends StatefulWidget {
  const _CompletionNotesDialog({required this.requestCode});

  final String requestCode;

  @override
  State<_CompletionNotesDialog> createState() => _CompletionNotesDialogState();
}

class _CompletionNotesDialogState extends State<_CompletionNotesDialog> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();

  static const List<String> _quickTemplates = [
    'Pasien diterima keluarga dengan baik',
    'Pasien diserahkan ke RS rujukan',
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_notesController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text('Selesaikan ${widget.requestCode}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Isi catatan singkat penyelesaian pengantaran untuk arsip operasional RSUD.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Catatan Penyelesaian',
                  hintText: 'Contoh: Pasien telah diterima dengan baik.',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Catatan penyelesaian wajib diisi'
                    : null,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final template in _quickTemplates)
                    ActionChip(
                      label: Text(template),
                      onPressed: () {
                        _notesController.text = template;
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: _submit,
          child: const Text('Simpan & Selesai'),
        ),
      ],
    );
  }
}

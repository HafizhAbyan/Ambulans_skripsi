import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_enums.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/status_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/maps_launcher.dart';
import '../../data/models/ai_dispatch_recommendation.dart';
import '../../data/models/ambulance_request.dart';
import '../../data/models/ambulance_unit.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_provider.dart';
import 'admin_provider.dart';

class AdminRequestDetailScreen extends StatefulWidget {
  const AdminRequestDetailScreen({
    super.key,
    required this.requestId,
  });

  final String requestId;

  @override
  State<AdminRequestDetailScreen> createState() =>
      _AdminRequestDetailScreenState();
}

class _AdminRequestDetailScreenState extends State<AdminRequestDetailScreen> {
  String? _selectedDriverId;
  String? _selectedUnitId;
  bool _initializedSelections = false;

  void _syncInitialSelections(
    AmbulanceRequest request,
    List<AppUser> availableDrivers,
    List<AmbulanceUnit> availableUnits,
  ) {
    if (_initializedSelections) return;
    _initializedSelections = true;
    _applyRecommendedSelections(
      request.aiRecommendation,
      availableDrivers,
      availableUnits,
    );
  }

  void _applyRecommendedSelections(
    AiDispatchRecommendation? ai,
    List<AppUser> availableDrivers,
    List<AmbulanceUnit> availableUnits,
  ) {
    final recommendedDriverId = ai?.recommendedDriverId;
    if (recommendedDriverId != null &&
        availableDrivers.any((d) => d.id == recommendedDriverId)) {
      _selectedDriverId = recommendedDriverId;
    } else if (availableDrivers.isNotEmpty) {
      _selectedDriverId = availableDrivers.first.id;
    } else {
      _selectedDriverId = null;
    }

    final recommendedUnitId = ai?.recommendedUnitId;
    if (recommendedUnitId != null &&
        availableUnits.any((u) => u.id == recommendedUnitId)) {
      _selectedUnitId = recommendedUnitId;
    } else if (availableUnits.isNotEmpty) {
      _selectedUnitId = availableUnits.first.id;
    } else {
      _selectedUnitId = null;
    }
  }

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

  Future<void> _refreshAi(
    BuildContext context,
    AdminProvider provider,
    AmbulanceRequest request,
  ) async {
    final ok = await provider.refreshAiRecommendation(request.id);
    if (!context.mounted) return;
    if (ok) {
      final updated = provider.findRequestById(request.id);
      setState(() {
        _applyRecommendedSelections(
          updated?.aiRecommendation,
          provider.availableDrivers,
          provider.availableUnits,
        );
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Rekomendasi AI diperbarui sesuai kondisi armada terkini.'
              : (provider.errorMessage ?? 'Gagal memperbarui analisis AI.'),
        ),
      ),
    );
  }

  Future<void> _submitAssignment(
    BuildContext context,
    AdminProvider provider,
    AmbulanceRequest request,
  ) async {
    final adminId = context.read<AuthProvider>().currentUser?.id;
    if (adminId == null) return;

    final driverId = _selectedDriverId;
    final unitId = _selectedUnitId;
    if (driverId == null || unitId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih supir dan unit ambulans terlebih dahulu.'),
        ),
      );
      return;
    }

    final success = await provider.assignRequest(
      requestId: request.id,
      adminId: adminId,
      driverId: driverId,
      unitId: unitId,
    );
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Permintaan ${request.requestCode} berhasil ditugaskan.'
              : (provider.errorMessage ?? 'Gagal menugaskan permintaan.'),
        ),
      ),
    );
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    AdminProvider provider,
    AmbulanceRequest request,
  ) async {
    final adminId = context.read<AuthProvider>().currentUser?.id;
    if (adminId == null) return;

    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tolak Permintaan?'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Berikan alasan penolakan untuk permintaan ${request.requestCode} agar diketahui perawat kamar.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alasan penolakan',
                    hintText: 'Contoh: Seluruh unit VIP sedang dalam rujukan luar kota.',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Alasan penolakan wajib diisi.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                minimumSize: const Size(0, 40),
              ),
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Tolak Permintaan'),
            ),
          ],
        );
      },
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();

    if (confirmed != true || !context.mounted) return;

    final success = await provider.rejectRequest(
      requestId: request.id,
      adminId: adminId,
      rejectionReason: reason,
    );
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Permintaan ${request.requestCode} telah ditolak.'
              : (provider.errorMessage ?? 'Gagal menolak permintaan.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final request = provider.findRequestById(widget.requestId);
    final theme = Theme.of(context);

    if (request == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Operasi')),
        body: const Center(
          child: Text('Data permintaan tidak ditemukan.'),
        ),
      );
    }

    final ward = provider.findWardById(request.wardId);
    final nurse = provider.findUserById(request.nurseId);
    final admin = provider.findUserById(request.adminId);
    final assignedDriver = provider.findUserById(request.driverId);
    final assignedUnit = provider.findUnitById(request.unitId);

    final availableDrivers = provider.availableDrivers;
    final availableUnits = provider.availableUnits;
    _syncInitialSelections(request, availableDrivers, availableUnits);

    final validDriverId = availableDrivers.any((d) => d.id == _selectedDriverId)
        ? _selectedDriverId
        : (availableDrivers.isNotEmpty ? availableDrivers.first.id : null);
    final validUnitId = availableUnits.any((u) => u.id == _selectedUnitId)
        ? _selectedUnitId
        : (availableUnits.isNotEmpty ? availableUnits.first.id : null);

    if (validDriverId != _selectedDriverId || validUnitId != _selectedUnitId) {
      _selectedDriverId = validDriverId;
      _selectedUnitId = validUnitId;
    }

    final ai = request.aiRecommendation;
    final aiDriver = provider.findUserById(ai?.recommendedDriverId);
    final aiUnit = provider.findUnitById(ai?.recommendedUnitId);

    return Scaffold(
      appBar: AppBar(
        title: Text(request.requestCode),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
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
                          request.serviceCategory.label,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      StatusBadge(status: request.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (ai != null) PriorityBadge(priority: ai.priorityLevel),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          DateFormatter.formatDateTime(request.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.bed_outlined,
                    label: 'Kamar / Bangsal',
                    value: ward?.displayName ?? request.wardId,
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Pemohon (Perawat)',
                    value: nurse?.fullName ?? request.nurseId,
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'No. RM / Kode Pasien',
                    value: request.patientRefCode,
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Alamat Tujuan',
                    value: request.destinationAddress,
                  ),
                  if (request.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.notes_outlined,
                      label: 'Catatan Kondisi',
                      value: request.notes,
                    ),
                  ],
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _openMaps(context, request),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Buka Refer Link di Google Maps'),
                  ),
                ],
              ),
            ),
          ),
          if (ai != null) ...[
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFF0FDFA),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 20,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Rekomendasi AI Dispatcher',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        PriorityBadge(priority: ai.priorityLevel),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.medical_services_outlined,
                      label: 'Tipe Unit Disarankan',
                      value: ai.recommendedVehicleType.label,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      icon: Icons.person_pin_circle_outlined,
                      label: 'Supir Disarankan',
                      value: aiDriver != null
                          ? '${aiDriver.fullName} (${aiDriver.todayTripCount} trip hari ini)'
                          : 'Belum ada supir siap yang cocok',
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      icon: Icons.local_shipping_outlined,
                      label: 'Unit Disarankan',
                      value: aiUnit != null
                          ? '${aiUnit.plateNumber} • ${aiUnit.vehicleType.label}'
                          : 'Belum ada unit tersedia yang cocok',
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        ai.reason,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    if (request.status == RequestStatus.pending) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: provider.isSubmitting
                                  ? null
                                  : () => _refreshAi(context, provider, request),
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Analisis Ulang'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: provider.isSubmitting
                                  ? null
                                  : () {
                                      setState(() {
                                        _applyRecommendedSelections(
                                          ai,
                                          availableDrivers,
                                          availableUnits,
                                        );
                                      });
                                    },
                              icon: const Icon(Icons.bolt_outlined, size: 18),
                              label: const Text('Pakai Saran AI'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (request.status == RequestStatus.pending) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Penugasan Supir & Unit Ambulans',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Keputusan akhir tetap di tangan Admin (Human-in-the-loop). Anda dapat mengikuti saran AI atau memilih kandidat lain.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (availableDrivers.isEmpty || availableUnits.isEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                availableDrivers.isEmpty && availableUnits.isEmpty
                                    ? 'Belum ada supir siap dan unit tersedia saat ini.'
                                    : availableDrivers.isEmpty
                                        ? 'Belum ada supir berstatus aktif & siap bertugas.'
                                        : 'Belum ada unit ambulans berstatus tersedia.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFFB45309),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    DropdownButtonFormField<String>(
                      initialValue: validDriverId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Supir Ambulans',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: availableDrivers.map((driver) {
                        final isRecommended =
                            driver.id == ai?.recommendedDriverId;
                        return DropdownMenuItem<String>(
                          value: driver.id,
                          child: Text(
                            '${driver.fullName} (${driver.todayTripCount} trip)'
                            '${isRecommended ? ' ★ Saran AI' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: provider.isSubmitting
                          ? null
                          : (value) => setState(() => _selectedDriverId = value),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: validUnitId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Unit Ambulans',
                        prefixIcon: Icon(Icons.local_shipping_outlined),
                      ),
                      items: availableUnits.map((unit) {
                        final isRecommended =
                            unit.id == ai?.recommendedUnitId;
                        return DropdownMenuItem<String>(
                          value: unit.id,
                          child: Text(
                            '${unit.plateNumber} • ${unit.vehicleType.label}'
                            '${isRecommended ? ' ★ Saran AI' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: provider.isSubmitting
                          ? null
                          : (value) => setState(() => _selectedUnitId = value),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: (provider.isSubmitting ||
                              validDriverId == null ||
                              validUnitId == null)
                          ? null
                          : () => _submitAssignment(context, provider, request),
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(
                        provider.isSubmitting
                            ? 'Memproses...'
                            : 'Setujui & Tugaskan',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(color: theme.colorScheme.error),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: provider.isSubmitting
                          ? null
                          : () => _showRejectDialog(context, provider, request),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Tolak Permintaan'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monitoring Penugasan & Linimasa',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (admin != null) ...[
                    _InfoRow(
                      icon: Icons.admin_panel_settings_outlined,
                      label: 'Dispatcher Penanggung Jawab',
                      value: admin.fullName,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (assignedDriver != null) ...[
                    _InfoRow(
                      icon: Icons.person_outline,
                      label: 'Supir Bertugas',
                      value: assignedDriver.fullName,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (assignedUnit != null) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.local_shipping_outlined,
                          size: 18,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Unit Ambulans',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${assignedUnit.plateNumber} (${assignedUnit.vehicleType.label})',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  UnitStatusBadge(status: assignedUnit.status),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (request.rejectionReason != null &&
                      request.rejectionReason!.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Alasan Penolakan',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: const Color(0xFFB91C1C),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            request.rejectionReason!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF7F1D1D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (request.completionNotes != null &&
                      request.completionNotes!.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catatan Penyelesaian Supir',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: const Color(0xFF15803D),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            request.completionNotes!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF14532D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  _TimelineStep(
                    title: 'Permintaan Dibuat',
                    subtitle: DateFormatter.formatDateTime(request.createdAt),
                    isDone: true,
                  ),
                  if (request.status == RequestStatus.rejected)
                    const _TimelineStep(
                      title: 'Permintaan Ditolak Admin',
                      subtitle: 'Ditutup dengan alasan penolakan',
                      isDone: true,
                      isError: true,
                      isLast: true,
                    )
                  else if (request.status == RequestStatus.cancelled)
                    const _TimelineStep(
                      title: 'Permintaan Dibatalkan Perawat',
                      subtitle: 'Dibatalkan sebelum penugasan',
                      isDone: true,
                      isError: true,
                      isLast: true,
                    )
                  else ...[
                    _TimelineStep(
                      title: 'Supir & Unit Ditugaskan',
                      subtitle: request.assignedAt != null
                          ? DateFormatter.formatDateTime(request.assignedAt!)
                          : 'Menunggu verifikasi Admin',
                      isDone: request.status.index >= RequestStatus.assigned.index &&
                          request.status != RequestStatus.pending,
                    ),
                    _TimelineStep(
                      title: 'Menuju Lokasi Penjemputan',
                      subtitle: request.status.index >= RequestStatus.onPickup.index &&
                              request.status != RequestStatus.pending
                          ? 'Supir sedang menuju bangsal/RS'
                          : 'Belum dimulai',
                      isDone: request.status.index >= RequestStatus.onPickup.index &&
                          request.status != RequestStatus.pending,
                    ),
                    _TimelineStep(
                      title: 'Dalam Perjalanan ke Tujuan',
                      subtitle: request.status.index >= RequestStatus.inTransit.index &&
                              request.status != RequestStatus.pending
                          ? 'Pasien dalam pengantaran'
                          : 'Belum dimulai',
                      isDone: request.status.index >= RequestStatus.inTransit.index &&
                          request.status != RequestStatus.pending,
                    ),
                    _TimelineStep(
                      title: 'Tugas Selesai',
                      subtitle: request.completedAt != null
                          ? DateFormatter.formatDateTime(request.completedAt!)
                          : 'Menunggu penyelesaian supir',
                      isDone: request.status == RequestStatus.completed,
                      isLast: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.isDone,
    this.isError = false,
    this.isLast = false,
  });

  final String title;
  final String subtitle;
  final bool isDone;
  final bool isError;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dotColor = isError
        ? const Color(0xFFB91C1C)
        : (isDone ? AppTheme.primaryColor : AppTheme.subtleBorder);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 14,
              height: 14,
              margin: const EdgeInsets.only(top: 3),
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 28,
                color: isDone && !isError
                    ? AppTheme.primaryColor.withValues(alpha: 0.35)
                    : AppTheme.subtleBorder,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isDone ? FontWeight.w600 : FontWeight.w500,
                    color: isError
                        ? const Color(0xFFB91C1C)
                        : (isDone
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

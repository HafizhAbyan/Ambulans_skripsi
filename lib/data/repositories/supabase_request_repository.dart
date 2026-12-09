import '../../core/constants/app_enums.dart';
import '../datasources/supabase_data_source.dart';
import '../models/ambulance_request.dart';
import '../models/ambulance_unit.dart';
import '../models/app_user.dart';
import '../models/ward.dart';
import '../services/ai_dispatch_service.dart';
import 'request_repository.dart';

class SupabaseRequestRepository implements RequestRepository {
  SupabaseRequestRepository({
    required this.dataSource,
    required this.aiDispatchService,
  });

  final SupabaseDataSource dataSource;
  final AiDispatchService aiDispatchService;

  @override
  Future<List<AmbulanceRequest>> getRequests({
    RequestStatus? status,
    String? wardId,
    String? driverId,
  }) async {
    await dataSource.syncMasterCache();

    var query = dataSource.client.from('ambulance_requests').select();
    if (status != null) {
      query = query.eq('status', status.apiValue);
    }
    if (wardId != null) {
      query = query.eq('ward_id', wardId);
    }
    if (driverId != null) {
      query = query.eq('driver_id', driverId);
    }

    final rows = await query.order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map(
          (row) => AmbulanceRequest.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<AmbulanceRequest?> getRequestById(String requestId) async {
    await dataSource.ensureMasterCacheLoaded();
    final row = await dataSource.client
        .from('ambulance_requests')
        .select()
        .eq('id', requestId)
        .maybeSingle();
    if (row == null) return null;
    return AmbulanceRequest.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<AmbulanceRequest> createRequest({
    required String wardId,
    required String nurseId,
    required ServiceCategory serviceCategory,
    required String patientRefCode,
    required String destinationAddress,
    String? mapsReferUrl,
    String notes = '',
  }) async {
    final trimmedPatientCode = patientRefCode.trim();
    final trimmedDestination = destinationAddress.trim();
    final trimmedNotes = notes.trim();
    final normalizedMapsUrl =
        (mapsReferUrl != null && mapsReferUrl.trim().isNotEmpty)
            ? mapsReferUrl.trim()
            : null;

    await dataSource.syncMasterCache();

    final recommendation = await aiDispatchService.analyzeAndRecommend(
      serviceCategory: serviceCategory,
      notes: trimmedNotes,
      destinationAddress: trimmedDestination,
      availableDrivers: dataSource.cachedUsers,
      availableUnits: dataSource.cachedUnits,
    );

    final now = DateTime.now();
    final requestCode = await _generateNextRequestCode(now.year);
    final newRequest = AmbulanceRequest(
      id: 'req-${now.microsecondsSinceEpoch}',
      requestCode: requestCode,
      wardId: wardId,
      nurseId: nurseId,
      serviceCategory: serviceCategory,
      patientRefCode: trimmedPatientCode,
      destinationAddress: trimmedDestination,
      mapsReferUrl: normalizedMapsUrl,
      notes: trimmedNotes,
      aiRecommendation: recommendation,
      status: RequestStatus.pending,
      createdAt: now,
    );

    final inserted = await dataSource.client
        .from('ambulance_requests')
        .insert(newRequest.toJson())
        .select()
        .single();

    return AmbulanceRequest.fromJson(Map<String, dynamic>.from(inserted));
  }

  Future<String> _generateNextRequestCode(int year) async {
    final prefix = 'AMB-$year-';
    final rows = await dataSource.client
        .from('ambulance_requests')
        .select('request_code')
        .like('request_code', '$prefix%');

    var maxSeq = 0;
    for (final row in rows as List<dynamic>) {
      final code = (row as Map)['request_code'] as String? ?? '';
      if (!code.startsWith(prefix)) continue;
      final suffix = int.tryParse(code.substring(prefix.length));
      if (suffix != null && suffix > maxSeq) {
        maxSeq = suffix;
      }
    }

    final nextSeq = maxSeq + 1;
    return '$prefix${nextSeq.toString().padLeft(3, '0')}';
  }

  @override
  Future<AmbulanceRequest> cancelRequest(String requestId) async {
    final existing = await getRequestById(requestId);
    if (existing == null) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Hanya permintaan dengan status Menunggu Verifikasi yang dapat dibatalkan.',
      );
    }

    final updated = await dataSource.client
        .from('ambulance_requests')
        .update({'status': RequestStatus.cancelled.apiValue})
        .eq('id', requestId)
        .select()
        .single();

    return AmbulanceRequest.fromJson(Map<String, dynamic>.from(updated));
  }

  @override
  Future<AmbulanceRequest> assignRequest({
    required String requestId,
    required String adminId,
    required String driverId,
    required String unitId,
  }) async {
    final existing = await getRequestById(requestId);
    if (existing == null) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Hanya permintaan berstatus Menunggu Verifikasi yang dapat ditugaskan.',
      );
    }

    final driverRow = await dataSource.client
        .from('users')
        .select(SupabaseDataSource.userPublicColumns)
        .eq('id', driverId)
        .maybeSingle();
    if (driverRow == null) {
      throw StateError('Supir yang dipilih tidak ditemukan.');
    }
    final driver = AppUser.fromJson(Map<String, dynamic>.from(driverRow));
    if (driver.role != UserRole.driver ||
        !driver.isActive ||
        !driver.isAvailable) {
      throw StateError(
        'Supir ${driver.fullName} tidak sedang dalam status aktif dan siap bertugas.',
      );
    }

    final unitRow = await dataSource.client
        .from('ambulance_units')
        .select()
        .eq('id', unitId)
        .maybeSingle();
    if (unitRow == null) {
      throw StateError('Unit ambulans yang dipilih tidak ditemukan.');
    }
    final unit = AmbulanceUnit.fromJson(Map<String, dynamic>.from(unitRow));
    if (unit.status != AmbulanceUnitStatus.available) {
      throw StateError(
        'Unit ambulans ${unit.plateNumber} tidak dalam status tersedia.',
      );
    }

    final updatedRequestRow = await dataSource.client
        .from('ambulance_requests')
        .update({
          'admin_id': adminId,
          'driver_id': driverId,
          'unit_id': unitId,
          'status': RequestStatus.assigned.apiValue,
          'assigned_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', requestId)
        .select()
        .single();

    await Future.wait([
      dataSource.client
          .from('ambulance_units')
          .update({'status': AmbulanceUnitStatus.inUse.apiValue})
          .eq('id', unitId),
      dataSource.client
          .from('users')
          .update({'today_trip_count': driver.todayTripCount + 1})
          .eq('id', driverId),
    ]);

    await dataSource.syncMasterCache();
    return AmbulanceRequest.fromJson(
      Map<String, dynamic>.from(updatedRequestRow),
    );
  }

  @override
  Future<AmbulanceRequest> rejectRequest({
    required String requestId,
    required String adminId,
    required String rejectionReason,
  }) async {
    final trimmedReason = rejectionReason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Alasan penolakan wajib diisi.');
    }

    final existing = await getRequestById(requestId);
    if (existing == null) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Hanya permintaan berstatus Menunggu Verifikasi yang dapat ditolak.',
      );
    }

    final updated = await dataSource.client
        .from('ambulance_requests')
        .update({
          'admin_id': adminId,
          'status': RequestStatus.rejected.apiValue,
          'rejection_reason': trimmedReason,
        })
        .eq('id', requestId)
        .select()
        .single();

    return AmbulanceRequest.fromJson(Map<String, dynamic>.from(updated));
  }

  @override
  Future<AmbulanceRequest> refreshAiRecommendation(String requestId) async {
    final existing = await getRequestById(requestId);
    if (existing == null) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Rekomendasi AI hanya dapat diperbarui untuk permintaan yang masih menunggu verifikasi.',
      );
    }

    await dataSource.syncMasterCache();
    final recommendation = await aiDispatchService.analyzeAndRecommend(
      serviceCategory: existing.serviceCategory,
      notes: existing.notes,
      destinationAddress: existing.destinationAddress,
      availableDrivers: dataSource.cachedUsers,
      availableUnits: dataSource.cachedUnits,
    );

    final updated = await dataSource.client
        .from('ambulance_requests')
        .update({'ai_recommendation': recommendation.toJson()})
        .eq('id', requestId)
        .select()
        .single();

    return AmbulanceRequest.fromJson(Map<String, dynamic>.from(updated));
  }

  @override
  Future<AmbulanceRequest> updateDriverTaskStatus({
    required String requestId,
    required String driverId,
    required RequestStatus nextStatus,
    String? completionNotes,
  }) async {
    final existing = await getRequestById(requestId);
    if (existing == null) {
      throw StateError('Tugas ambulans tidak ditemukan.');
    }
    if (existing.driverId != driverId) {
      throw StateError(
        'Anda tidak memiliki akses untuk memperbarui tugas ini.',
      );
    }
    if (existing.status.nextDriverStatus != nextStatus) {
      throw StateError(
        'Transisi status dari "${existing.status.label}" ke "${nextStatus.label}" tidak valid.',
      );
    }

    if (nextStatus == RequestStatus.completed) {
      final trimmedNotes = completionNotes?.trim() ?? '';
      if (trimmedNotes.isEmpty) {
        throw ArgumentError(
          'Catatan penyelesaian wajib diisi sebelum menyelesaikan tugas.',
        );
      }

      final updatedRow = await dataSource.client
          .from('ambulance_requests')
          .update({
            'status': RequestStatus.completed.apiValue,
            'completed_at': DateTime.now().toUtc().toIso8601String(),
            'completion_notes': trimmedNotes,
          })
          .eq('id', requestId)
          .select()
          .single();

      if (existing.unitId != null) {
        await _releaseUnitIfNoOtherActiveTask(
          unitId: existing.unitId!,
          completedRequestId: existing.id,
        );
      }

      await dataSource.syncMasterCache();
      return AmbulanceRequest.fromJson(Map<String, dynamic>.from(updatedRow));
    }

    final updatedRow = await dataSource.client
        .from('ambulance_requests')
        .update({'status': nextStatus.apiValue})
        .eq('id', requestId)
        .select()
        .single();

    return AmbulanceRequest.fromJson(Map<String, dynamic>.from(updatedRow));
  }

  Future<void> _releaseUnitIfNoOtherActiveTask({
    required String unitId,
    required String completedRequestId,
  }) async {
    final unitRow = await dataSource.client
        .from('ambulance_units')
        .select()
        .eq('id', unitId)
        .maybeSingle();
    if (unitRow == null) return;

    final unit = AmbulanceUnit.fromJson(Map<String, dynamic>.from(unitRow));
    if (unit.status != AmbulanceUnitStatus.inUse) return;

    final otherActive = await dataSource.client
        .from('ambulance_requests')
        .select('id')
        .eq('unit_id', unitId)
        .neq('id', completedRequestId)
        .inFilter('status', [
          RequestStatus.assigned.apiValue,
          RequestStatus.onPickup.apiValue,
          RequestStatus.inTransit.apiValue,
        ]);

    if ((otherActive as List<dynamic>).isEmpty) {
      await dataSource.client
          .from('ambulance_units')
          .update({'status': AmbulanceUnitStatus.available.apiValue})
          .eq('id', unitId);
    }
  }

  @override
  Future<AppUser> updateDriverAvailability({
    required String driverId,
    required bool isAvailable,
  }) async {
    final row = await dataSource.client
        .from('users')
        .select(SupabaseDataSource.userPublicColumns)
        .eq('id', driverId)
        .eq('role', UserRole.driver.apiValue)
        .maybeSingle();
    if (row == null) {
      throw StateError('Akun supir tidak ditemukan.');
    }

    final updatedRow = await dataSource.client
        .from('users')
        .update({'is_available': isAvailable})
        .eq('id', driverId)
        .select(SupabaseDataSource.userPublicColumns)
        .single();

    final updated = AppUser.fromJson(Map<String, dynamic>.from(updatedRow));
    dataSource.upsertUser(updated);
    return updated;
  }

  @override
  Ward? findWardById(String? wardId) => dataSource.findWardById(wardId);

  @override
  AppUser? findUserById(String? userId) => dataSource.findUserById(userId);

  @override
  AmbulanceUnit? findUnitById(String? unitId) => dataSource.findUnitById(unitId);
}

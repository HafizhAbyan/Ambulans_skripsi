import '../../core/constants/app_enums.dart';
import '../datasources/mock_data_source.dart';
import '../models/ambulance_request.dart';
import '../models/ambulance_unit.dart';
import '../models/app_user.dart';
import '../models/ward.dart';
import '../services/ai_dispatch_service.dart';

/// Contract for ambulance request operations.
/// Designed so MockRequestRepository can be swapped with RemoteRequestRepository
/// when the RSUD REST API is ready.
abstract class RequestRepository {
  Future<List<AmbulanceRequest>> getRequests({
    RequestStatus? status,
    String? wardId,
    String? driverId,
  });

  Future<AmbulanceRequest?> getRequestById(String requestId);

  Future<AmbulanceRequest> createRequest({
    required String wardId,
    required String nurseId,
    required ServiceCategory serviceCategory,
    required String patientRefCode,
    required String destinationAddress,
    String? mapsReferUrl,
    String notes = '',
  });

  Future<AmbulanceRequest> cancelRequest(String requestId);

  Future<AmbulanceRequest> assignRequest({
    required String requestId,
    required String adminId,
    required String driverId,
    required String unitId,
  });

  Future<AmbulanceRequest> rejectRequest({
    required String requestId,
    required String adminId,
    required String rejectionReason,
  });

  Future<AmbulanceRequest> refreshAiRecommendation(String requestId);

  Future<AmbulanceRequest> updateDriverTaskStatus({
    required String requestId,
    required String driverId,
    required RequestStatus nextStatus,
    String? completionNotes,
  });

  Future<AppUser> updateDriverAvailability({
    required String driverId,
    required bool isAvailable,
  });

  Ward? findWardById(String? wardId);

  AppUser? findUserById(String? userId);

  AmbulanceUnit? findUnitById(String? unitId);
}

class MockRequestRepository implements RequestRepository {
  MockRequestRepository({
    required this.dataSource,
    required this.aiDispatchService,
  });

  final MockDataSource dataSource;
  final AiDispatchService aiDispatchService;

  @override
  Future<List<AmbulanceRequest>> getRequests({
    RequestStatus? status,
    String? wardId,
    String? driverId,
  }) async {
    final filtered = dataSource.requests.where((request) {
      if (status != null && request.status != status) return false;
      if (wardId != null && request.wardId != wardId) return false;
      if (driverId != null && request.driverId != driverId) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return filtered;
  }

  @override
  Future<AmbulanceRequest?> getRequestById(String requestId) async {
    for (final request in dataSource.requests) {
      if (request.id == requestId) return request;
    }
    return null;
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

    final recommendation = await aiDispatchService.analyzeAndRecommend(
      serviceCategory: serviceCategory,
      notes: trimmedNotes,
      destinationAddress: trimmedDestination,
      availableDrivers: dataSource.users,
      availableUnits: dataSource.units,
    );

    final now = DateTime.now();
    var nextNumber = dataSource.requests.length + 1;
    while (dataSource.requests.any((r) => r.id == 'req-$nextNumber')) {
      nextNumber++;
    }

    final newRequest = AmbulanceRequest(
      id: 'req-$nextNumber',
      requestCode:
          'AMB-${now.year}-${nextNumber.toString().padLeft(3, '0')}',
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

    dataSource.requests.add(newRequest);
    return newRequest;
  }

  @override
  Future<AmbulanceRequest> cancelRequest(String requestId) async {
    final index =
        dataSource.requests.indexWhere((request) => request.id == requestId);
    if (index == -1) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }

    final existing = dataSource.requests[index];
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Hanya permintaan dengan status Menunggu Verifikasi yang dapat dibatalkan.',
      );
    }

    final updated = existing.copyWith(status: RequestStatus.cancelled);
    dataSource.requests[index] = updated;
    return updated;
  }

  @override
  Future<AmbulanceRequest> assignRequest({
    required String requestId,
    required String adminId,
    required String driverId,
    required String unitId,
  }) async {
    final reqIndex =
        dataSource.requests.indexWhere((request) => request.id == requestId);
    if (reqIndex == -1) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }

    final existing = dataSource.requests[reqIndex];
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Hanya permintaan berstatus Menunggu Verifikasi yang dapat ditugaskan.',
      );
    }

    final driverIndex = dataSource.users.indexWhere((u) => u.id == driverId);
    if (driverIndex == -1) {
      throw StateError('Supir yang dipilih tidak ditemukan.');
    }
    final driver = dataSource.users[driverIndex];
    if (driver.role != UserRole.driver ||
        !driver.isActive ||
        !driver.isAvailable) {
      throw StateError(
        'Supir ${driver.fullName} tidak sedang dalam status aktif dan siap bertugas.',
      );
    }

    final unitIndex = dataSource.units.indexWhere((u) => u.id == unitId);
    if (unitIndex == -1) {
      throw StateError('Unit ambulans yang dipilih tidak ditemukan.');
    }
    final unit = dataSource.units[unitIndex];
    if (unit.status != AmbulanceUnitStatus.available) {
      throw StateError(
        'Unit ambulans ${unit.plateNumber} tidak dalam status tersedia.',
      );
    }

    final updatedRequest = existing.copyWith(
      adminId: adminId,
      driverId: driverId,
      unitId: unitId,
      status: RequestStatus.assigned,
      assignedAt: DateTime.now(),
    );
    dataSource.requests[reqIndex] = updatedRequest;

    dataSource.units[unitIndex] = unit.copyWith(
      status: AmbulanceUnitStatus.inUse,
    );
    dataSource.users[driverIndex] = driver.copyWith(
      todayTripCount: driver.todayTripCount + 1,
    );

    return updatedRequest;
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

    final reqIndex =
        dataSource.requests.indexWhere((request) => request.id == requestId);
    if (reqIndex == -1) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }

    final existing = dataSource.requests[reqIndex];
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Hanya permintaan berstatus Menunggu Verifikasi yang dapat ditolak.',
      );
    }

    final updated = existing.copyWith(
      adminId: adminId,
      status: RequestStatus.rejected,
      rejectionReason: trimmedReason,
    );
    dataSource.requests[reqIndex] = updated;
    return updated;
  }

  @override
  Future<AmbulanceRequest> refreshAiRecommendation(String requestId) async {
    final reqIndex =
        dataSource.requests.indexWhere((request) => request.id == requestId);
    if (reqIndex == -1) {
      throw StateError('Permintaan ambulans tidak ditemukan.');
    }

    final existing = dataSource.requests[reqIndex];
    if (existing.status != RequestStatus.pending) {
      throw StateError(
        'Rekomendasi AI hanya dapat diperbarui untuk permintaan yang masih menunggu verifikasi.',
      );
    }

    final recommendation = await aiDispatchService.analyzeAndRecommend(
      serviceCategory: existing.serviceCategory,
      notes: existing.notes,
      destinationAddress: existing.destinationAddress,
      availableDrivers: dataSource.users,
      availableUnits: dataSource.units,
    );

    final updated = existing.copyWith(aiRecommendation: recommendation);
    dataSource.requests[reqIndex] = updated;
    return updated;
  }

  @override
  Future<AmbulanceRequest> updateDriverTaskStatus({
    required String requestId,
    required String driverId,
    required RequestStatus nextStatus,
    String? completionNotes,
  }) async {
    final reqIndex =
        dataSource.requests.indexWhere((request) => request.id == requestId);
    if (reqIndex == -1) {
      throw StateError('Tugas ambulans tidak ditemukan.');
    }

    final existing = dataSource.requests[reqIndex];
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

      final completedRequest = existing.copyWith(
        status: RequestStatus.completed,
        completedAt: DateTime.now(),
        completionNotes: trimmedNotes,
      );
      dataSource.requests[reqIndex] = completedRequest;

      if (existing.unitId != null) {
        final unitIndex =
            dataSource.units.indexWhere((unit) => unit.id == existing.unitId);
        if (unitIndex != -1) {
          final unit = dataSource.units[unitIndex];
          final hasOtherActiveTask = dataSource.requests.any(
            (r) =>
                r.id != existing.id &&
                r.unitId == existing.unitId &&
                r.status.isChatOpen,
          );
          if (unit.status == AmbulanceUnitStatus.inUse && !hasOtherActiveTask) {
            dataSource.units[unitIndex] = unit.copyWith(
              status: AmbulanceUnitStatus.available,
            );
          }
        }
      }

      return completedRequest;
    }

    final updated = existing.copyWith(status: nextStatus);
    dataSource.requests[reqIndex] = updated;
    return updated;
  }

  @override
  Future<AppUser> updateDriverAvailability({
    required String driverId,
    required bool isAvailable,
  }) async {
    final userIndex = dataSource.users.indexWhere(
      (user) => user.id == driverId && user.role == UserRole.driver,
    );
    if (userIndex == -1) {
      throw StateError('Akun supir tidak ditemukan.');
    }

    final updated = dataSource.users[userIndex].copyWith(
      isAvailable: isAvailable,
    );
    dataSource.users[userIndex] = updated;
    return updated;
  }

  @override
  Ward? findWardById(String? wardId) => dataSource.findWardById(wardId);

  @override
  AppUser? findUserById(String? userId) => dataSource.findUserById(userId);

  @override
  AmbulanceUnit? findUnitById(String? unitId) => dataSource.findUnitById(unitId);
}

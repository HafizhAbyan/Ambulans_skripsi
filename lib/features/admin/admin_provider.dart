import 'package:flutter/foundation.dart';

import '../../core/constants/app_enums.dart';
import '../../data/models/ambulance_request.dart';
import '../../data/models/ambulance_unit.dart';
import '../../data/models/app_user.dart';
import '../../data/models/ward.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/request_repository.dart';

enum AdminRequestStatusFilter {
  all,
  pending,
  inProgress,
  completed,
  closed;

  String get label => switch (this) {
        AdminRequestStatusFilter.all => 'Semua',
        AdminRequestStatusFilter.pending => 'Menunggu',
        AdminRequestStatusFilter.inProgress => 'Berjalan',
        AdminRequestStatusFilter.completed => 'Selesai',
        AdminRequestStatusFilter.closed => 'Tolak/Batal',
      };
}

enum AdminMasterSegment {
  users,
  wards,
  units;

  String get label => switch (this) {
        AdminMasterSegment.users => 'Akun User',
        AdminMasterSegment.wards => 'Kamar/Bangsal',
        AdminMasterSegment.units => 'Unit Ambulans',
      };
}

class AdminProvider extends ChangeNotifier {
  AdminProvider({
    required this.requestRepository,
    required this.adminRepository,
  });

  final RequestRepository requestRepository;
  final AdminRepository adminRepository;

  List<AmbulanceRequest> _requests = [];
  List<AppUser> _users = [];
  List<Ward> _wards = [];
  List<AmbulanceUnit> _units = [];

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  String _requestSearchQuery = '';
  AdminRequestStatusFilter _requestStatusFilter = AdminRequestStatusFilter.all;
  ServiceCategory? _requestCategoryFilter;
  AiPriorityLevel? _requestPriorityFilter;

  AdminMasterSegment _masterSegment = AdminMasterSegment.users;
  String _masterSearchQuery = '';

  List<AmbulanceRequest> get allRequests => List.unmodifiable(_requests);
  List<AppUser> get allUsers => List.unmodifiable(_users);
  List<Ward> get allWards => List.unmodifiable(_wards);
  List<AmbulanceUnit> get allUnits => List.unmodifiable(_units);

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  String get requestSearchQuery => _requestSearchQuery;
  AdminRequestStatusFilter get requestStatusFilter => _requestStatusFilter;
  ServiceCategory? get requestCategoryFilter => _requestCategoryFilter;
  AiPriorityLevel? get requestPriorityFilter => _requestPriorityFilter;

  AdminMasterSegment get masterSegment => _masterSegment;
  String get masterSearchQuery => _masterSearchQuery;

  int get activeSecondaryFilterCount =>
      (_requestCategoryFilter != null ? 1 : 0) +
      (_requestPriorityFilter != null ? 1 : 0);

  int get pendingCount =>
      _requests.where((r) => r.status == RequestStatus.pending).length;

  int get inProgressCount =>
      _requests.where((r) => r.status.isChatOpen).length;

  int get completedCount =>
      _requests.where((r) => r.status == RequestStatus.completed).length;

  int get rejectedOrCancelledCount => _requests
      .where(
        (r) =>
            r.status == RequestStatus.rejected ||
            r.status == RequestStatus.cancelled,
      )
      .length;

  int get availableUnitsCount =>
      _units.where((u) => u.status == AmbulanceUnitStatus.available).length;

  int get inUseUnitsCount =>
      _units.where((u) => u.status == AmbulanceUnitStatus.inUse).length;

  int get maintenanceUnitsCount =>
      _units.where((u) => u.status == AmbulanceUnitStatus.maintenance).length;

  int get availableDriversCount => _users
      .where((u) => u.role == UserRole.driver && u.isActive && u.isAvailable)
      .length;

  List<AppUser> get availableDrivers {
    final drivers = _users
        .where((u) => u.role == UserRole.driver && u.isActive && u.isAvailable)
        .toList()
      ..sort((a, b) => a.todayTripCount.compareTo(b.todayTripCount));
    return drivers;
  }

  List<AmbulanceUnit> get availableUnits {
    return _units
        .where((u) => u.status == AmbulanceUnitStatus.available)
        .toList(growable: false);
  }

  Map<AiPriorityLevel, int> get countsByPriority {
    final counts = <AiPriorityLevel, int>{
      for (final level in AiPriorityLevel.values) level: 0,
    };
    for (final request in _requests) {
      final level = request.aiRecommendation?.priorityLevel;
      if (level != null) {
        counts[level] = (counts[level] ?? 0) + 1;
      }
    }
    return counts;
  }

  List<AmbulanceRequest> get priorityQueuePreview {
    final pending = _requests
        .where((r) => r.status == RequestStatus.pending)
        .toList()
      ..sort(_comparePendingPriority);
    if (pending.length >= 3) {
      return pending.take(3).toList(growable: false);
    }

    final active = _requests
        .where((r) => r.status.isChatOpen)
        .toList(growable: false);
    return [...pending, ...active].take(3).toList(growable: false);
  }

  List<AmbulanceRequest> get filteredRequests {
    final items = _filterRequests(
      statusFilter: _requestStatusFilter,
      categoryFilter: _requestCategoryFilter,
      priorityFilter: _requestPriorityFilter,
      searchQuery: _requestSearchQuery,
    );
    if (_requestStatusFilter == AdminRequestStatusFilter.pending) {
      items.sort(_comparePendingPriority);
    }
    return items;
  }

  int countMatchingRequests({
    ServiceCategory? categoryFilter,
    AiPriorityLevel? priorityFilter,
  }) {
    return _filterRequests(
      statusFilter: _requestStatusFilter,
      categoryFilter: categoryFilter,
      priorityFilter: priorityFilter,
      searchQuery: _requestSearchQuery,
    ).length;
  }

  List<AmbulanceRequest> _filterRequests({
    required AdminRequestStatusFilter statusFilter,
    required ServiceCategory? categoryFilter,
    required AiPriorityLevel? priorityFilter,
    required String searchQuery,
  }) {
    final query = searchQuery.trim().toLowerCase();
    return _requests.where((request) {
      final matchesStatus = switch (statusFilter) {
        AdminRequestStatusFilter.all => true,
        AdminRequestStatusFilter.pending =>
          request.status == RequestStatus.pending,
        AdminRequestStatusFilter.inProgress => request.status.isChatOpen,
        AdminRequestStatusFilter.completed =>
          request.status == RequestStatus.completed,
        AdminRequestStatusFilter.closed =>
          request.status == RequestStatus.rejected ||
              request.status == RequestStatus.cancelled,
      };
      if (!matchesStatus) return false;

      if (categoryFilter != null &&
          request.serviceCategory != categoryFilter) {
        return false;
      }

      if (priorityFilter != null &&
          request.aiRecommendation?.priorityLevel != priorityFilter) {
        return false;
      }

      if (query.isNotEmpty) {
        final wardName = findWardById(request.wardId)?.displayName ?? '';
        final driverName = findUserById(request.driverId)?.fullName ?? '';
        final plate = findUnitById(request.unitId)?.plateNumber ?? '';

        final matched =
            request.requestCode.toLowerCase().contains(query) ||
            request.patientRefCode.toLowerCase().contains(query) ||
            request.destinationAddress.toLowerCase().contains(query) ||
            wardName.toLowerCase().contains(query) ||
            driverName.toLowerCase().contains(query) ||
            plate.toLowerCase().contains(query);
        if (!matched) return false;
      }
      return true;
    }).toList();
  }

  int _comparePendingPriority(AmbulanceRequest a, AmbulanceRequest b) {
    final rankA = _priorityRank(a.aiRecommendation?.priorityLevel);
    final rankB = _priorityRank(b.aiRecommendation?.priorityLevel);
    if (rankA != rankB) return rankA.compareTo(rankB);
    return b.createdAt.compareTo(a.createdAt);
  }

  int _priorityRank(AiPriorityLevel? level) {
    return switch (level) {
      AiPriorityLevel.high => 0,
      AiPriorityLevel.medium => 1,
      AiPriorityLevel.normal => 2,
      null => 3,
    };
  }

  List<AppUser> get filteredUsers {
    final query = _masterSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_users);
    return _users.where((user) {
      final wardName = findWardById(user.wardId)?.name ?? '';
      return user.fullName.toLowerCase().contains(query) ||
          user.username.toLowerCase().contains(query) ||
          user.role.label.toLowerCase().contains(query) ||
          wardName.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  List<Ward> get filteredWards {
    final query = _masterSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_wards);
    return _wards.where((ward) {
      return ward.name.toLowerCase().contains(query) ||
          ward.building.toLowerCase().contains(query) ||
          ward.floor.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  List<AmbulanceUnit> get filteredUnits {
    final query = _masterSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_units);
    return _units.where((unit) {
      return unit.plateNumber.toLowerCase().contains(query) ||
          unit.vehicleType.label.toLowerCase().contains(query) ||
          unit.status.label.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  AmbulanceRequest? findRequestById(String requestId) {
    for (final request in _requests) {
      if (request.id == requestId) return request;
    }
    return null;
  }

  Ward? findWardById(String? wardId) {
    if (wardId == null) return null;
    for (final ward in _wards) {
      if (ward.id == wardId) return ward;
    }
    return requestRepository.findWardById(wardId);
  }

  AppUser? findUserById(String? userId) {
    if (userId == null) return null;
    for (final user in _users) {
      if (user.id == userId) return user;
    }
    return requestRepository.findUserById(userId);
  }

  AmbulanceUnit? findUnitById(String? unitId) {
    if (unitId == null) return null;
    for (final unit in _units) {
      if (unit.id == unitId) return unit;
    }
    return requestRepository.findUnitById(unitId);
  }

  Future<void> loadAll({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      await _syncAllFromRepositories();
      if (silent) _errorMessage = null;
    } catch (e) {
      if (!silent) {
        _errorMessage = _formatError(e);
      }
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> _syncAllFromRepositories() async {
    final results = await Future.wait([
      requestRepository.getRequests(),
      adminRepository.getUsers(),
      adminRepository.getWards(),
      adminRepository.getUnits(),
    ]);
    _requests = results[0] as List<AmbulanceRequest>;
    _users = results[1] as List<AppUser>;
    _wards = results[2] as List<Ward>;
    _units = results[3] as List<AmbulanceUnit>;
  }

  void setRequestSearchQuery(String query) {
    if (_requestSearchQuery == query) return;
    _requestSearchQuery = query;
    notifyListeners();
  }

  void setRequestStatusFilter(AdminRequestStatusFilter filter) {
    if (_requestStatusFilter == filter) return;
    _requestStatusFilter = filter;
    notifyListeners();
  }

  void setSecondaryFilters({
    ServiceCategory? category,
    AiPriorityLevel? priority,
  }) {
    _requestCategoryFilter = category;
    _requestPriorityFilter = priority;
    notifyListeners();
  }

  void resetRequestFilters() {
    _requestSearchQuery = '';
    _requestStatusFilter = AdminRequestStatusFilter.all;
    _requestCategoryFilter = null;
    _requestPriorityFilter = null;
    notifyListeners();
  }

  void setMasterSegment(AdminMasterSegment segment) {
    if (_masterSegment == segment) return;
    _masterSegment = segment;
    notifyListeners();
  }

  void setMasterSearchQuery(String query) {
    if (_masterSearchQuery == query) return;
    _masterSearchQuery = query;
    notifyListeners();
  }

  Future<bool> assignRequest({
    required String requestId,
    required String adminId,
    required String driverId,
    required String unitId,
  }) async {
    return _runMutation(() async {
      await requestRepository.assignRequest(
        requestId: requestId,
        adminId: adminId,
        driverId: driverId,
        unitId: unitId,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> rejectRequest({
    required String requestId,
    required String adminId,
    required String rejectionReason,
  }) async {
    return _runMutation(() async {
      await requestRepository.rejectRequest(
        requestId: requestId,
        adminId: adminId,
        rejectionReason: rejectionReason,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> refreshAiRecommendation(String requestId) async {
    return _runMutation(() async {
      await requestRepository.refreshAiRecommendation(requestId);
      await _syncAllFromRepositories();
    });
  }

  Future<bool> createUser({
    required String username,
    required String password,
    required String fullName,
    required UserRole role,
    String? wardId,
    bool isAvailable = true,
    bool isActive = true,
  }) async {
    return _runMutation(() async {
      await adminRepository.createUser(
        username: username,
        password: password,
        fullName: fullName,
        role: role,
        wardId: wardId,
        isAvailable: isAvailable,
        isActive: isActive,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> updateUser({
    required String id,
    required String fullName,
    required UserRole role,
    String? wardId,
    required bool isAvailable,
    required bool isActive,
    String? newPassword,
  }) async {
    return _runMutation(() async {
      await adminRepository.updateUser(
        id: id,
        fullName: fullName,
        role: role,
        wardId: wardId,
        isAvailable: isAvailable,
        isActive: isActive,
        newPassword: newPassword,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> deleteUser({
    required String id,
    required String currentAdminId,
  }) async {
    return _runMutation(() async {
      await adminRepository.deleteUser(
        id: id,
        currentAdminId: currentAdminId,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> createWard({
    required String name,
    required String floor,
    required String building,
  }) async {
    return _runMutation(() async {
      await adminRepository.createWard(
        name: name,
        floor: floor,
        building: building,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> updateWard({
    required String id,
    required String name,
    required String floor,
    required String building,
  }) async {
    return _runMutation(() async {
      await adminRepository.updateWard(
        id: id,
        name: name,
        floor: floor,
        building: building,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> deleteWard(String id) async {
    return _runMutation(() async {
      await adminRepository.deleteWard(id);
      await _syncAllFromRepositories();
    });
  }

  Future<bool> createUnit({
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    AmbulanceUnitStatus status = AmbulanceUnitStatus.available,
  }) async {
    return _runMutation(() async {
      await adminRepository.createUnit(
        plateNumber: plateNumber,
        vehicleType: vehicleType,
        status: status,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> updateUnit({
    required String id,
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    required AmbulanceUnitStatus status,
  }) async {
    return _runMutation(() async {
      await adminRepository.updateUnit(
        id: id,
        plateNumber: plateNumber,
        vehicleType: vehicleType,
        status: status,
      );
      await _syncAllFromRepositories();
    });
  }

  Future<bool> deleteUnit(String id) async {
    return _runMutation(() async {
      await adminRepository.deleteUnit(id);
      await _syncAllFromRepositories();
    });
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = _formatError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _formatError(Object error) {
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Input tidak valid.';
    }
    if (error is StateError) {
      return error.message;
    }
    return error.toString();
  }
}

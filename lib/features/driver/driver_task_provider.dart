import 'package:flutter/foundation.dart';

import '../../core/constants/app_enums.dart';
import '../../data/models/ambulance_request.dart';
import '../../data/models/ambulance_unit.dart';
import '../../data/models/app_user.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/ward.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/request_repository.dart';

enum DriverTaskStatusFilter {
  all,
  active,
  assigned,
  onPickup,
  inTransit,
  completed;

  String get label => switch (this) {
        DriverTaskStatusFilter.all => 'Semua',
        DriverTaskStatusFilter.active => 'Aktif',
        DriverTaskStatusFilter.assigned => 'Ditugaskan',
        DriverTaskStatusFilter.onPickup => 'Penjemputan',
        DriverTaskStatusFilter.inTransit => 'Perjalanan',
        DriverTaskStatusFilter.completed => 'Selesai',
      };
}

class DriverTaskProvider extends ChangeNotifier {
  DriverTaskProvider({
    required this.requestRepository,
    required this.chatRepository,
  });

  final RequestRepository requestRepository;
  final ChatRepository chatRepository;

  List<AmbulanceRequest> _tasks = [];
  Map<String, ChatMessage> _latestMessagesByRequestId = {};
  String _searchQuery = '';
  DriverTaskStatusFilter _statusFilter = DriverTaskStatusFilter.all;
  ServiceCategory? _categoryFilter;
  AiPriorityLevel? _priorityFilter;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<AmbulanceRequest> get allTasks => List.unmodifiable(_tasks);

  String get searchQuery => _searchQuery;

  DriverTaskStatusFilter get statusFilter => _statusFilter;

  ServiceCategory? get categoryFilter => _categoryFilter;

  AiPriorityLevel? get priorityFilter => _priorityFilter;

  bool get isLoading => _isLoading;

  bool get isSubmitting => _isSubmitting;

  String? get errorMessage => _errorMessage;

  int _statusProgressRank(RequestStatus status) => switch (status) {
        RequestStatus.inTransit => 0,
        RequestStatus.onPickup => 1,
        RequestStatus.assigned => 2,
        _ => 3,
      };

  List<AmbulanceRequest> get activeTasks {
    final active = _tasks
        .where((r) => r.status.isChatOpen)
        .toList(growable: false);
    active.sort((a, b) {
      final rankCmp =
          _statusProgressRank(a.status).compareTo(_statusProgressRank(b.status));
      if (rankCmp != 0) return rankCmp;
      final aTime = a.assignedAt ?? a.createdAt;
      final bTime = b.assignedAt ?? b.createdAt;
      return bTime.compareTo(aTime);
    });
    return active;
  }

  List<AmbulanceRequest> get recentActiveTasks =>
      activeTasks.take(3).toList(growable: false);

  AmbulanceRequest? get currentActiveTask =>
      activeTasks.isNotEmpty ? activeTasks.first : null;

  List<AmbulanceRequest> get completedTasks => _tasks
      .where((r) => r.status == RequestStatus.completed)
      .toList(growable: false);

  List<AmbulanceRequest> get chatTasks {
    final list = _tasks.toList(growable: false);
    list.sort((a, b) {
      final aOpen = a.status.isChatOpen ? 0 : 1;
      final bOpen = b.status.isChatOpen ? 0 : 1;
      if (aOpen != bOpen) return aOpen.compareTo(bOpen);
      final aTime = _latestMessagesByRequestId[a.id]?.sentAt ?? a.createdAt;
      final bTime = _latestMessagesByRequestId[b.id]?.sentAt ?? b.createdAt;
      return bTime.compareTo(aTime);
    });
    return list;
  }

  int get activeTaskCount => activeTasks.length;

  int get activeChatCount => activeTasks.length;

  int get assignedCount =>
      _tasks.where((r) => r.status == RequestStatus.assigned).length;

  int get onPickupCount =>
      _tasks.where((r) => r.status == RequestStatus.onPickup).length;

  int get inTransitCount =>
      _tasks.where((r) => r.status == RequestStatus.inTransit).length;

  int get completedCount =>
      _tasks.where((r) => r.status == RequestStatus.completed).length;

  Map<ServiceCategory, int> get countsByCategory {
    final counts = <ServiceCategory, int>{
      for (final category in ServiceCategory.values) category: 0,
    };
    for (final task in _tasks) {
      counts[task.serviceCategory] = (counts[task.serviceCategory] ?? 0) + 1;
    }
    return counts;
  }

  int get activeSecondaryFilterCount =>
      (_categoryFilter != null ? 1 : 0) + (_priorityFilter != null ? 1 : 0);

  List<AmbulanceRequest> get filteredTasks => _applyFilters(
        category: _categoryFilter,
        priority: _priorityFilter,
      );

  int countMatching({
    ServiceCategory? category,
    AiPriorityLevel? priority,
  }) =>
      _applyFilters(category: category, priority: priority).length;

  List<AmbulanceRequest> _applyFilters({
    ServiceCategory? category,
    AiPriorityLevel? priority,
  }) {
    final query = _searchQuery.trim().toLowerCase();
    return _tasks.where((r) {
      final matchesStatus = switch (_statusFilter) {
        DriverTaskStatusFilter.all => true,
        DriverTaskStatusFilter.active => r.status.isChatOpen,
        DriverTaskStatusFilter.assigned => r.status == RequestStatus.assigned,
        DriverTaskStatusFilter.onPickup => r.status == RequestStatus.onPickup,
        DriverTaskStatusFilter.inTransit => r.status == RequestStatus.inTransit,
        DriverTaskStatusFilter.completed => r.status == RequestStatus.completed,
      };
      if (!matchesStatus) return false;

      if (category != null && r.serviceCategory != category) {
        return false;
      }

      if (priority != null && r.aiRecommendation?.priorityLevel != priority) {
        return false;
      }

      if (query.isNotEmpty) {
        final wardName =
            requestRepository.findWardById(r.wardId)?.displayName.toLowerCase() ??
                '';
        final nurseName =
            requestRepository.findUserById(r.nurseId)?.fullName.toLowerCase() ??
                '';
        final matchesQuery = r.requestCode.toLowerCase().contains(query) ||
            r.patientRefCode.toLowerCase().contains(query) ||
            r.destinationAddress.toLowerCase().contains(query) ||
            wardName.contains(query) ||
            nurseName.contains(query);
        if (!matchesQuery) return false;
      }

      return true;
    }).toList(growable: false);
  }

  ChatMessage? latestMessageFor(String requestId) =>
      _latestMessagesByRequestId[requestId];

  Future<void> _syncTasksAndPreviews(String driverId) async {
    _tasks = await requestRepository.getRequests(driverId: driverId);
    final taskIds = _tasks.map((r) => r.id).toList(growable: false);
    _latestMessagesByRequestId = await chatRepository.getLatestMessages(taskIds);
  }

  Future<void> loadTasks(String driverId, {bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      await _syncTasksAndPreviews(driverId);
      if (silent) _errorMessage = null;
    } catch (e) {
      if (!silent) {
        _errorMessage = 'Gagal memuat daftar tugas: $e';
      }
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> refreshChatPreviews() async {
    final taskIds = _tasks.map((r) => r.id).toList(growable: false);
    _latestMessagesByRequestId = await chatRepository.getLatestMessages(taskIds);
    notifyListeners();
  }

  Future<bool> advanceTaskStatus({
    required String requestId,
    required String driverId,
    required RequestStatus nextStatus,
    String? completionNotes,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await requestRepository.updateDriverTaskStatus(
        requestId: requestId,
        driverId: driverId,
        nextStatus: nextStatus,
        completionNotes: completionNotes,
      );
      await _syncTasksAndPreviews(driverId);
      return true;
    } on ArgumentError catch (e) {
      _errorMessage = e.message?.toString() ?? 'Input tidak valid.';
      return false;
    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui status tugas: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> toggleAvailability({
    required String driverId,
    required bool isAvailable,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await requestRepository.updateDriverAvailability(
        driverId: driverId,
        isAvailable: isAvailable,
      );
      return true;
    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui status kesiapan: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(DriverTaskStatusFilter filter) {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    notifyListeners();
  }

  void setSecondaryFilters({
    ServiceCategory? category,
    AiPriorityLevel? priority,
  }) {
    if (_categoryFilter == category && _priorityFilter == priority) return;
    _categoryFilter = category;
    _priorityFilter = priority;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _statusFilter = DriverTaskStatusFilter.all;
    _categoryFilter = null;
    _priorityFilter = null;
    notifyListeners();
  }

  AmbulanceRequest? findLoadedTaskById(String requestId) {
    for (final task in _tasks) {
      if (task.id == requestId) return task;
    }
    return null;
  }

  Ward? findWardById(String? wardId) => requestRepository.findWardById(wardId);

  AppUser? findUserById(String? userId) =>
      requestRepository.findUserById(userId);

  AmbulanceUnit? findUnitById(String? unitId) =>
      requestRepository.findUnitById(unitId);
}

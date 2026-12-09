import 'package:flutter/foundation.dart';

import '../../core/constants/app_enums.dart';
import '../../data/models/ambulance_request.dart';
import '../../data/models/ambulance_unit.dart';
import '../../data/models/app_user.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/ward.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/request_repository.dart';

enum NurseHistoryStatusFilter {
  all,
  pending,
  inProgress,
  completed,
  rejected,
  cancelled;

  String get label => switch (this) {
        NurseHistoryStatusFilter.all => 'Semua',
        NurseHistoryStatusFilter.pending => 'Menunggu',
        NurseHistoryStatusFilter.inProgress => 'Berjalan',
        NurseHistoryStatusFilter.completed => 'Selesai',
        NurseHistoryStatusFilter.rejected => 'Ditolak',
        NurseHistoryStatusFilter.cancelled => 'Dibatalkan',
      };
}

class NurseRequestProvider extends ChangeNotifier {
  NurseRequestProvider({
    required this.requestRepository,
    required this.chatRepository,
  });

  final RequestRepository requestRepository;
  final ChatRepository chatRepository;

  List<AmbulanceRequest> _requests = [];
  Map<String, ChatMessage> _latestMessagesByRequestId = {};
  String _searchQuery = '';
  NurseHistoryStatusFilter _historyStatusFilter = NurseHistoryStatusFilter.all;
  ServiceCategory? _historyCategoryFilter;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<AmbulanceRequest> get allRequests => List.unmodifiable(_requests);

  String get searchQuery => _searchQuery;

  NurseHistoryStatusFilter get historyStatusFilter => _historyStatusFilter;

  ServiceCategory? get historyCategoryFilter => _historyCategoryFilter;

  bool get isLoading => _isLoading;

  bool get isSubmitting => _isSubmitting;

  String? get errorMessage => _errorMessage;

  List<AmbulanceRequest> get activeRequests =>
      _requests.where((r) => !r.status.isTerminal).toList(growable: false);

  List<AmbulanceRequest> get recentActiveRequests =>
      activeRequests.take(3).toList(growable: false);

  List<AmbulanceRequest> get chatRequests =>
      _requests.where((r) => r.driverId != null).toList(growable: false);

  int get activeChatCount => _requests
      .where((r) => r.driverId != null && r.status.isChatOpen)
      .length;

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

  Map<ServiceCategory, int> get countsByCategory {
    final counts = <ServiceCategory, int>{
      for (final category in ServiceCategory.values) category: 0,
    };
    for (final request in _requests) {
      counts[request.serviceCategory] =
          (counts[request.serviceCategory] ?? 0) + 1;
    }
    return counts;
  }

  List<AmbulanceRequest> get filteredHistoryRequests {
    final query = _searchQuery.trim().toLowerCase();
    return _requests.where((r) {
      final matchesStatus = switch (_historyStatusFilter) {
        NurseHistoryStatusFilter.all => true,
        NurseHistoryStatusFilter.pending => r.status == RequestStatus.pending,
        NurseHistoryStatusFilter.inProgress => r.status.isChatOpen,
        NurseHistoryStatusFilter.completed =>
          r.status == RequestStatus.completed,
        NurseHistoryStatusFilter.rejected => r.status == RequestStatus.rejected,
        NurseHistoryStatusFilter.cancelled =>
          r.status == RequestStatus.cancelled,
      };
      if (!matchesStatus) return false;

      if (_historyCategoryFilter != null &&
          r.serviceCategory != _historyCategoryFilter) {
        return false;
      }

      if (query.isNotEmpty) {
        final inCode = r.requestCode.toLowerCase().contains(query);
        final inPatient = r.patientRefCode.toLowerCase().contains(query);
        final inDestination =
            r.destinationAddress.toLowerCase().contains(query);
        if (!inCode && !inPatient && !inDestination) return false;
      }

      return true;
    }).toList(growable: false);
  }

  ChatMessage? latestMessageFor(String requestId) =>
      _latestMessagesByRequestId[requestId];

  Future<void> _syncRequestsAndPreviews(String wardId) async {
    _requests = await requestRepository.getRequests(wardId: wardId);
    final chatIds = chatRequests.map((r) => r.id).toList(growable: false);
    _latestMessagesByRequestId =
        await chatRepository.getLatestMessages(chatIds);
  }

  Future<void> loadRequests(String wardId, {bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      await _syncRequestsAndPreviews(wardId);
      if (silent) _errorMessage = null;
    } catch (e) {
      if (!silent) {
        _errorMessage = 'Gagal memuat daftar pesanan: $e';
      }
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> refreshChatPreviews() async {
    final chatIds = chatRequests.map((r) => r.id).toList(growable: false);
    _latestMessagesByRequestId =
        await chatRepository.getLatestMessages(chatIds);
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setHistoryStatusFilter(NurseHistoryStatusFilter filter) {
    if (_historyStatusFilter == filter) return;
    _historyStatusFilter = filter;
    notifyListeners();
  }

  void setHistoryCategoryFilter(ServiceCategory? category) {
    if (_historyCategoryFilter == category) return;
    _historyCategoryFilter = category;
    notifyListeners();
  }

  void resetHistoryFilters() {
    _searchQuery = '';
    _historyStatusFilter = NurseHistoryStatusFilter.all;
    _historyCategoryFilter = null;
    notifyListeners();
  }

  Future<AmbulanceRequest?> createRequest({
    required String wardId,
    required String nurseId,
    required ServiceCategory serviceCategory,
    required String patientRefCode,
    required String destinationAddress,
    String? mapsReferUrl,
    String notes = '',
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await requestRepository.createRequest(
        wardId: wardId,
        nurseId: nurseId,
        serviceCategory: serviceCategory,
        patientRefCode: patientRefCode,
        destinationAddress: destinationAddress,
        mapsReferUrl: mapsReferUrl,
        notes: notes,
      );
      await _syncRequestsAndPreviews(wardId);
      return created;
    } catch (e) {
      _errorMessage = 'Gagal membuat permintaan ambulans: $e';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> cancelRequest({
    required String requestId,
    required String wardId,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await requestRepository.cancelRequest(requestId);
      await _syncRequestsAndPreviews(wardId);
      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Gagal membatalkan permintaan ambulans: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  AmbulanceRequest? findLoadedRequestById(String requestId) {
    for (final request in _requests) {
      if (request.id == requestId) return request;
    }
    return null;
  }

  Ward? findWardById(String? wardId) => requestRepository.findWardById(wardId);

  AppUser? findUserById(String? userId) =>
      requestRepository.findUserById(userId);

  AmbulanceUnit? findUnitById(String? unitId) =>
      requestRepository.findUnitById(unitId);
}

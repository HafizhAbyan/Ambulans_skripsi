import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/demo_control_service.dart';
import '../../core/constants/app_enums.dart';
import '../../data/models/ambulance_request.dart';
import '../auth/auth_provider.dart';
import '../chat/request_chat_screen.dart';
import '../profile/profile_tab_view.dart';
import 'create_request_screen.dart';
import 'nurse_request_detail_screen.dart';
import 'nurse_request_provider.dart';
import 'tabs/nurse_chat_list_tab.dart';
import 'tabs/nurse_dashboard_tab.dart';
import 'tabs/nurse_history_tab.dart';

class NurseHomeScreen extends StatefulWidget {
  const NurseHomeScreen({super.key});

  @override
  State<NurseHomeScreen> createState() => _NurseHomeScreenState();
}

class _NurseHomeScreenState extends State<NurseHomeScreen> {
  int _currentIndex = 0;
  StreamSubscription<String>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reloadRequests();
      _realtimeSubscription =
          context.read<DemoControlService>().tableChanges.listen((table) {
        if (!mounted) return;
        if (table == 'ambulance_requests' ||
            table == 'chat_messages' ||
            table == 'users' ||
            table == 'wards' ||
            table == 'ambulance_units') {
          _reloadRequests(silent: true);
        }
      });
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _reloadRequests({bool silent = false}) async {
    final wardId = context.read<AuthProvider>().currentUser?.wardId;
    if (wardId == null) return;
    await context.read<NurseRequestProvider>().loadRequests(
          wardId,
          silent: silent,
        );
  }

  void _openCreateRequest([ServiceCategory? initialCategory]) {
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateRequestScreen(initialCategory: initialCategory),
      ),
    );
  }

  void _openDetail(AmbulanceRequest request) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NurseRequestDetailScreen(requestId: request.id),
      ),
    );
  }

  Future<void> _openChat(AmbulanceRequest request, String? driverName) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RequestChatScreen(
          request: request,
          counterpartLabel: driverName,
        ),
      ),
    );
    if (!mounted) return;
    await context.read<NurseRequestProvider>().refreshChatPreviews();
  }

  @override
  Widget build(BuildContext context) {
    final activeChatCount = context.select<NurseRequestProvider, int>(
      (provider) => provider.activeChatCount,
    );

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          NurseDashboardTab(
            onRefresh: _reloadRequests,
            onCreateRequest: _openCreateRequest,
            onViewAllHistory: () => setState(() => _currentIndex = 1),
            onOpenDetail: _openDetail,
            onOpenChat: _openChat,
          ),
          NurseHistoryTab(
            onRefresh: _reloadRequests,
            onCreateRequest: _openCreateRequest,
            onOpenDetail: _openDetail,
            onOpenChat: _openChat,
          ),
          NurseChatListTab(
            onRefresh: _reloadRequests,
            onOpenChat: _openChat,
          ),
          const ProfileTabView(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: activeChatCount,
              isLabelVisible: activeChatCount > 0,
              child: const Icon(Icons.chat_bubble_outline),
            ),
            selectedIcon: Badge.count(
              count: activeChatCount,
              isLabelVisible: activeChatCount > 0,
              child: const Icon(Icons.chat_bubble),
            ),
            label: 'Pesan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

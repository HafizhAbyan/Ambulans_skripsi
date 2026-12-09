import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/demo_control_service.dart';
import '../../core/utils/maps_launcher.dart';
import '../../data/models/ambulance_request.dart';
import '../auth/auth_provider.dart';
import '../chat/request_chat_screen.dart';
import '../profile/profile_tab_view.dart';
import 'driver_task_detail_screen.dart';
import 'driver_task_provider.dart';
import 'tabs/driver_chat_list_tab.dart';
import 'tabs/driver_dashboard_tab.dart';
import 'tabs/driver_tasks_tab.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  int _currentIndex = 0;
  StreamSubscription<String>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reloadTasks();
      _realtimeSubscription =
          context.read<DemoControlService>().tableChanges.listen((table) {
        if (!mounted) return;
        if (table == 'ambulance_requests' ||
            table == 'chat_messages' ||
            table == 'users' ||
            table == 'wards' ||
            table == 'ambulance_units') {
          _reloadTasks(silent: true);
          if (table == 'users') {
            context.read<AuthProvider>().refreshCurrentUser();
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _reloadTasks({bool silent = false}) async {
    final driverId = context.read<AuthProvider>().currentUser?.id;
    if (driverId == null) return;
    await context.read<DriverTaskProvider>().loadTasks(
          driverId,
          silent: silent,
        );
  }

  void _openTasksWithFilter(DriverTaskStatusFilter filter) {
    context.read<DriverTaskProvider>().setStatusFilter(filter);
    setState(() => _currentIndex = 1);
  }

  void _openDetail(AmbulanceRequest request) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DriverTaskDetailScreen(requestId: request.id),
      ),
    );
  }

  Future<void> _openMaps(AmbulanceRequest request) async {
    final opened = await MapsLauncher.openNavigation(
      referUrl: request.mapsReferUrl,
      destinationAddress: request.destinationAddress,
    );
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka aplikasi peta di perangkat ini.'),
        ),
      );
    }
  }

  Future<void> _openActiveMaps() async {
    final activeTask = context.read<DriverTaskProvider>().currentActiveTask;
    if (activeTask == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada tugas aktif untuk dibuka di Google Maps.'),
        ),
      );
      return;
    }
    await _openMaps(activeTask);
  }

  Future<void> _openChat(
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
    if (!mounted) return;
    await context.read<DriverTaskProvider>().refreshChatPreviews();
  }

  Future<void> _toggleAvailability() async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final nextAvailable = !user.isAvailable;
    final driverProvider = context.read<DriverTaskProvider>();
    final ok = await driverProvider.toggleAvailability(
      driverId: user.id,
      isAvailable: nextAvailable,
    );
    if (!mounted) return;

    if (ok) {
      await auth.refreshCurrentUser();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextAvailable
                ? 'Status diperbarui: Siap Bertugas.'
                : 'Status diperbarui: Tidak Bertugas.',
          ),
        ),
      );
    } else if (driverProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(driverProvider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTaskCount = context.select<DriverTaskProvider, int>(
      (provider) => provider.activeTaskCount,
    );
    final activeChatCount = context.select<DriverTaskProvider, int>(
      (provider) => provider.activeChatCount,
    );

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DriverDashboardTab(
            onRefresh: _reloadTasks,
            onOpenActiveTasks: () =>
                _openTasksWithFilter(DriverTaskStatusFilter.active),
            onViewAllTasks: () =>
                _openTasksWithFilter(DriverTaskStatusFilter.all),
            onOpenChatTab: () => setState(() => _currentIndex = 2),
            onOpenActiveMaps: _openActiveMaps,
            onToggleAvailability: _toggleAvailability,
            onOpenDetail: _openDetail,
            onOpenMaps: _openMaps,
            onOpenChat: _openChat,
          ),
          DriverTasksTab(
            onRefresh: _reloadTasks,
            onOpenDetail: _openDetail,
            onOpenMaps: _openMaps,
            onOpenChat: _openChat,
          ),
          DriverChatListTab(
            onRefresh: _reloadTasks,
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
          NavigationDestination(
            icon: Badge.count(
              count: activeTaskCount,
              isLabelVisible: activeTaskCount > 0,
              child: const Icon(Icons.assignment_outlined),
            ),
            selectedIcon: Badge.count(
              count: activeTaskCount,
              isLabelVisible: activeTaskCount > 0,
              child: const Icon(Icons.assignment),
            ),
            label: 'Tugas',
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

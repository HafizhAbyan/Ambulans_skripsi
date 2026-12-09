import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/demo_control_service.dart';
import '../../data/models/ambulance_request.dart';
import '../profile/profile_tab_view.dart';
import 'admin_provider.dart';
import 'admin_request_detail_screen.dart';
import 'tabs/admin_dashboard_tab.dart';
import 'tabs/admin_master_data_tab.dart';
import 'tabs/admin_operations_tab.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;
  StreamSubscription<String>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reloadAll();
      _realtimeSubscription =
          context.read<DemoControlService>().tableChanges.listen((table) {
        if (!mounted) return;
        if (table == 'ambulance_requests' ||
            table == 'users' ||
            table == 'wards' ||
            table == 'ambulance_units') {
          _reloadAll(silent: true);
        }
      });
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _reloadAll({bool silent = false}) async {
    await context.read<AdminProvider>().loadAll(silent: silent);
  }

  void _openOperationsWithStatus(AdminRequestStatusFilter filter) {
    context.read<AdminProvider>().setRequestStatusFilter(filter);
    setState(() => _currentIndex = 1);
  }

  void _openMasterWithSegment(AdminMasterSegment segment) {
    context.read<AdminProvider>().setMasterSegment(segment);
    setState(() => _currentIndex = 2);
  }

  void _openDetail(AmbulanceRequest request) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AdminRequestDetailScreen(requestId: request.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = context.select<AdminProvider, int>(
      (provider) => provider.pendingCount,
    );

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          AdminDashboardTab(
            onRefresh: _reloadAll,
            onOpenQueue: () =>
                _openOperationsWithStatus(AdminRequestStatusFilter.pending),
            onOpenInProgress: () =>
                _openOperationsWithStatus(AdminRequestStatusFilter.inProgress),
            onOpenMasterSegment: _openMasterWithSegment,
            onViewAllOperations: () =>
                _openOperationsWithStatus(AdminRequestStatusFilter.all),
            onOpenDetail: _openDetail,
          ),
          AdminOperationsTab(
            onRefresh: _reloadAll,
            onOpenDetail: _openDetail,
          ),
          AdminMasterDataTab(
            onRefresh: _reloadAll,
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
              count: pendingCount,
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.assignment_outlined),
            ),
            selectedIcon: Badge.count(
              count: pendingCount,
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.assignment),
            ),
            label: 'Operasional',
          ),
          const NavigationDestination(
            icon: Icon(Icons.dataset_outlined),
            selectedIcon: Icon(Icons.dataset),
            label: 'Master Data',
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

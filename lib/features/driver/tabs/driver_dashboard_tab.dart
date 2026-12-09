import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_request.dart';
import '../../auth/auth_provider.dart';
import '../driver_task_provider.dart';
import '../widgets/driver_stats_chart_card.dart';
import '../widgets/driver_task_card.dart';

class DriverDashboardTab extends StatelessWidget {
  const DriverDashboardTab({
    super.key,
    required this.onRefresh,
    required this.onOpenActiveTasks,
    required this.onViewAllTasks,
    required this.onOpenChatTab,
    required this.onOpenActiveMaps,
    required this.onToggleAvailability,
    required this.onOpenDetail,
    required this.onOpenMaps,
    required this.onOpenChat,
  });

  final Future<void> Function() onRefresh;
  final VoidCallback onOpenActiveTasks;
  final VoidCallback onViewAllTasks;
  final VoidCallback onOpenChatTab;
  final VoidCallback onOpenActiveMaps;
  final VoidCallback onToggleAvailability;
  final ValueChanged<AmbulanceRequest> onOpenDetail;
  final ValueChanged<AmbulanceRequest> onOpenMaps;
  final void Function(AmbulanceRequest, String?) onOpenChat;

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String _initialsFor(String fullName) {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final driverProvider = context.watch<DriverTaskProvider>();
    final theme = Theme.of(context);
    final user = auth.currentUser;
    final displayName = user?.fullName ?? '-';
    final isAvailable = user?.isAvailable ?? false;
    final currentTask = driverProvider.currentActiveTask;
    final recentActive = driverProvider.recentActiveTasks;

    final currentWardName = currentTask == null
        ? null
        : (driverProvider.findWardById(currentTask.wardId)?.name ??
            currentTask.wardId);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greetingText(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isAvailable
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isAvailable
                                    ? Icons.check_circle_outline
                                    : Icons.pause_circle_outline,
                                size: 15,
                                color: isAvailable
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF475569),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  isAvailable
                                      ? 'Supir Ambulans • Siap Bertugas'
                                      : 'Supir Ambulans • Tidak Bertugas',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: isAvailable
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFF475569),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFFCCFBF1),
                    child: Text(
                      _initialsFor(displayName),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppTheme.primaryColor,
                  Color(0xFF0E7490),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentTask != null
                            ? 'Tugas Aktif: ${currentTask.requestCode}'
                            : (isAvailable
                                ? 'Siap Menerima Tugas'
                                : 'Status Tidak Bertugas'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currentTask != null
                            ? '${currentTask.status.label} • $currentWardName'
                            : (isAvailable
                                ? 'Belum ada tugas aktif; pantau penugasan masuk'
                                : 'Aktifkan status siap bertugas untuk penugasan baru'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryColor,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: currentTask != null
                      ? () => onOpenDetail(currentTask)
                      : (isAvailable ? onViewAllTasks : onToggleAvailability),
                  child: Text(
                    currentTask != null
                        ? 'Buka'
                        : (isAvailable ? 'Lihat Tugas' : 'Aktifkan'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _DriverQuickAction(
                      icon: Icons.assignment_turned_in_outlined,
                      label: 'Tugas Aktif',
                      backgroundColor: const Color(0xFFCFFAFE),
                      iconColor: const Color(0xFF0E7490),
                      onTap: onOpenActiveTasks,
                    ),
                  ),
                  Expanded(
                    child: _DriverQuickAction(
                      icon: Icons.map_outlined,
                      label: 'Navigasi',
                      backgroundColor: const Color(0xFFE0F2FE),
                      iconColor: const Color(0xFF0369A1),
                      onTap: onOpenActiveMaps,
                    ),
                  ),
                  Expanded(
                    child: _DriverQuickAction(
                      icon: Icons.chat_bubble_outline,
                      label: 'Chat Perawat',
                      backgroundColor: const Color(0xFFCCFBF1),
                      iconColor: AppTheme.primaryColor,
                      onTap: onOpenChatTab,
                    ),
                  ),
                  Expanded(
                    child: _DriverQuickAction(
                      icon: isAvailable
                          ? Icons.pause_circle_outline
                          : Icons.play_circle_outline,
                      label: isAvailable ? 'Istirahat' : 'Siap Tugas',
                      backgroundColor: isAvailable
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFDCFCE7),
                      iconColor: isAvailable
                          ? const Color(0xFFB45309)
                          : const Color(0xFF15803D),
                      onTap: onToggleAvailability,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.local_shipping_outlined,
                  label: 'Tugas Aktif',
                  count: driverProvider.activeTaskCount,
                  backgroundColor: const Color(0xFFCFFAFE),
                  foregroundColor: const Color(0xFF0E7490),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.check_circle_outline,
                  label: 'Selesai',
                  count: driverProvider.completedCount,
                  backgroundColor: const Color(0xFFDCFCE7),
                  foregroundColor: const Color(0xFF15803D),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.route_outlined,
                  label: 'Trip Hari Ini',
                  count: user?.todayTripCount ?? 0,
                  backgroundColor: const Color(0xFFFEF3C7),
                  foregroundColor: const Color(0xFFB45309),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DriverStatsChartCard(
            assignedCount: driverProvider.assignedCount,
            onPickupCount: driverProvider.onPickupCount,
            inTransitCount: driverProvider.inTransitCount,
            completedCount: driverProvider.completedCount,
            countsByCategory: driverProvider.countsByCategory,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tugas Aktif Terbaru',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllTasks,
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (driverProvider.isLoading && driverProvider.allTasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (driverProvider.errorMessage != null &&
              driverProvider.allTasks.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  driverProvider.errorMessage!,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else if (recentActive.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 36,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tidak ada tugas aktif yang ditugaskan saat ini.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final task in recentActive)
              DriverTaskCard(
                request: task,
                ward: driverProvider.findWardById(task.wardId),
                nurse: driverProvider.findUserById(task.nurseId),
                unit: driverProvider.findUnitById(task.unitId),
                onTap: () => onOpenDetail(task),
                onMapsTap: () => onOpenMaps(task),
                onChatTap: task.status.isChatOpen
                    ? () {
                        final ward = driverProvider.findWardById(task.wardId);
                        final nurse = driverProvider.findUserById(task.nurseId);
                        final label = ward != null && nurse != null
                            ? '${ward.name} (${nurse.fullName})'
                            : (ward?.displayName ?? nurse?.fullName);
                        onOpenChat(task, label);
                      }
                    : null,
              ),
        ],
      ),
    );
  }
}

class _DriverQuickAction extends StatelessWidget {
  const _DriverQuickAction({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoMetricCard extends StatelessWidget {
  const _BentoMetricCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final int count;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(height: 8),
          Text(
            count.toString(),
            style: theme.textTheme.titleLarge?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

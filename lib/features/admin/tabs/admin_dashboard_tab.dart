import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_request.dart';
import '../../auth/auth_provider.dart';
import '../admin_provider.dart';
import '../widgets/admin_request_card.dart';
import '../widgets/admin_stats_chart_card.dart';

class AdminDashboardTab extends StatelessWidget {
  const AdminDashboardTab({
    super.key,
    required this.onRefresh,
    required this.onOpenQueue,
    required this.onOpenInProgress,
    required this.onOpenMasterSegment,
    required this.onViewAllOperations,
    required this.onOpenDetail,
  });

  final Future<void> Function() onRefresh;
  final VoidCallback onOpenQueue;
  final VoidCallback onOpenInProgress;
  final ValueChanged<AdminMasterSegment> onOpenMasterSegment;
  final VoidCallback onViewAllOperations;
  final ValueChanged<AmbulanceRequest> onOpenDetail;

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
    final adminProvider = context.watch<AdminProvider>();
    final theme = Theme.of(context);
    final user = auth.currentUser;
    final displayName = user?.fullName ?? '-';
    final previewItems = adminProvider.priorityQueuePreview;
    final pendingCount = adminProvider.pendingCount;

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
                            color: const Color(0xFFCCFBF1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.admin_panel_settings_outlined,
                                size: 15,
                                color: AppTheme.primaryColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Admin Dispatcher • RSUD',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: AppTheme.primaryColor,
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
                        pendingCount > 0
                            ? '$pendingCount Permintaan Menunggu'
                            : 'Antrean Terkendali',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pendingCount > 0
                            ? 'Tinjau rekomendasi AI dan tugaskan supir + unit'
                            : 'Pantau seluruh operasional dan armada RSUD',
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
                  onPressed: pendingCount > 0 ? onOpenQueue : onViewAllOperations,
                  child: Text(
                    pendingCount > 0 ? 'Tinjau' : 'Pantau',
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
                    child: _AdminQuickAction(
                      icon: Icons.pending_actions_outlined,
                      label: 'Antrean',
                      backgroundColor: const Color(0xFFFEF3C7),
                      iconColor: const Color(0xFFB45309),
                      onTap: onOpenQueue,
                    ),
                  ),
                  Expanded(
                    child: _AdminQuickAction(
                      icon: Icons.route_outlined,
                      label: 'Operasi Aktif',
                      backgroundColor: const Color(0xFFCFFAFE),
                      iconColor: const Color(0xFF0E7490),
                      onTap: onOpenInProgress,
                    ),
                  ),
                  Expanded(
                    child: _AdminQuickAction(
                      icon: Icons.manage_accounts_outlined,
                      label: 'Akun User',
                      backgroundColor: const Color(0xFFCCFBF1),
                      iconColor: AppTheme.primaryColor,
                      onTap: () => onOpenMasterSegment(AdminMasterSegment.users),
                    ),
                  ),
                  Expanded(
                    child: _AdminQuickAction(
                      icon: Icons.local_shipping_outlined,
                      label: 'Armada Unit',
                      backgroundColor: const Color(0xFFDCFCE7),
                      iconColor: const Color(0xFF15803D),
                      onTap: () => onOpenMasterSegment(AdminMasterSegment.units),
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
                  icon: Icons.hourglass_top_rounded,
                  label: 'Menunggu',
                  count: adminProvider.pendingCount,
                  backgroundColor: const Color(0xFFFEF3C7),
                  foregroundColor: const Color(0xFFB45309),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.local_shipping_outlined,
                  label: 'Berjalan',
                  count: adminProvider.inProgressCount,
                  backgroundColor: const Color(0xFFCFFAFE),
                  foregroundColor: const Color(0xFF0E7490),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.verified_outlined,
                  label: 'Unit Siap',
                  count: adminProvider.availableUnitsCount,
                  backgroundColor: const Color(0xFFDCFCE7),
                  foregroundColor: const Color(0xFF15803D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AdminStatsChartCard(
            pendingCount: adminProvider.pendingCount,
            inProgressCount: adminProvider.inProgressCount,
            completedCount: adminProvider.completedCount,
            rejectedOrCancelledCount: adminProvider.rejectedOrCancelledCount,
            countsByPriority: adminProvider.countsByPriority,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Antrean & Operasi Aktif',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllOperations,
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (adminProvider.isLoading && adminProvider.allRequests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (adminProvider.errorMessage != null &&
              adminProvider.allRequests.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  adminProvider.errorMessage!,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else if (previewItems.isEmpty)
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
                      'Tidak ada permintaan menunggu atau operasi aktif saat ini.',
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
            for (final request in previewItems)
              AdminRequestCard(
                request: request,
                ward: adminProvider.findWardById(request.wardId),
                driver: adminProvider.findUserById(request.driverId),
                unit: adminProvider.findUnitById(request.unitId),
                recommendedDriver: adminProvider.findUserById(
                  request.aiRecommendation?.recommendedDriverId,
                ),
                onTap: () => onOpenDetail(request),
              ),
        ],
      ),
    );
  }
}

class _AdminQuickAction extends StatelessWidget {
  const _AdminQuickAction({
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

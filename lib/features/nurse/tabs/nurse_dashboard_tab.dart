import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_request.dart';
import '../../auth/auth_provider.dart';
import '../nurse_request_provider.dart';
import '../widgets/nurse_request_card.dart';
import '../widgets/nurse_stats_chart_card.dart';

class NurseDashboardTab extends StatelessWidget {
  const NurseDashboardTab({
    super.key,
    required this.onRefresh,
    required this.onCreateRequest,
    required this.onViewAllHistory,
    required this.onOpenDetail,
    required this.onOpenChat,
  });

  final Future<void> Function() onRefresh;
  final ValueChanged<ServiceCategory?> onCreateRequest;
  final VoidCallback onViewAllHistory;
  final ValueChanged<AmbulanceRequest> onOpenDetail;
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
    final ward = auth.currentWard;
    final user = auth.currentUser;
    final requestProvider = context.watch<NurseRequestProvider>();
    final theme = Theme.of(context);
    final recentActive = requestProvider.recentActiveRequests;
    final displayName = user?.fullName ?? '-';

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
                                Icons.bed_outlined,
                                size: 15,
                                color: AppTheme.primaryColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  ward?.displayName ??
                                      'Unit kamar belum terhubung',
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
                        'Butuh Ambulans Bangsal?',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ajukan penjemputan atau rujukan pasien',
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
                  onPressed:
                      ward == null ? null : () => onCreateRequest(null),
                  child: const Text(
                    'Ajukan',
                    style: TextStyle(fontWeight: FontWeight.bold),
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
                    child: _CategoryIconShortcut(
                      icon: Icons.home_outlined,
                      label: 'Rawat Inap',
                      backgroundColor: const Color(0xFFCCFBF1),
                      iconColor: const Color(0xFF0F766E),
                      onTap: ward == null
                          ? null
                          : () => onCreateRequest(ServiceCategory.discharge),
                    ),
                  ),
                  Expanded(
                    child: _CategoryIconShortcut(
                      icon: Icons.local_hospital_outlined,
                      label: 'Jenazah',
                      backgroundColor: const Color(0xFFF1F5F9),
                      iconColor: const Color(0xFF475569),
                      onTap: ward == null
                          ? null
                          : () => onCreateRequest(ServiceCategory.deceased),
                    ),
                  ),
                  Expanded(
                    child: _CategoryIconShortcut(
                      icon: Icons.emergency_outlined,
                      label: 'Rujukan VIP',
                      backgroundColor: const Color(0xFFE0F2FE),
                      iconColor: const Color(0xFF0369A1),
                      onTap: ward == null
                          ? null
                          : () => onCreateRequest(ServiceCategory.vipReferral),
                    ),
                  ),
                  Expanded(
                    child: _CategoryIconShortcut(
                      icon: Icons.medical_services_outlined,
                      label: 'Khusus',
                      backgroundColor: const Color(0xFFFEF3C7),
                      iconColor: const Color(0xFFD97706),
                      onTap: ward == null
                          ? null
                          : () => onCreateRequest(ServiceCategory.special),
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
                  count: requestProvider.pendingCount,
                  backgroundColor: const Color(0xFFFEF3C7),
                  foregroundColor: const Color(0xFFB45309),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.local_shipping_outlined,
                  label: 'Berjalan',
                  count: requestProvider.inProgressCount,
                  backgroundColor: const Color(0xFFCFFAFE),
                  foregroundColor: const Color(0xFF0E7490),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoMetricCard(
                  icon: Icons.check_circle_outline,
                  label: 'Selesai',
                  count: requestProvider.completedCount,
                  backgroundColor: const Color(0xFFDCFCE7),
                  foregroundColor: const Color(0xFF15803D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          NurseStatsChartCard(
            countsByCategory: requestProvider.countsByCategory,
            pendingCount: requestProvider.pendingCount,
            inProgressCount: requestProvider.inProgressCount,
            completedCount: requestProvider.completedCount,
            rejectedOrCancelledCount: requestProvider.rejectedOrCancelledCount,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pesanan Aktif Terbaru',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllHistory,
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (requestProvider.isLoading && requestProvider.allRequests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (requestProvider.errorMessage != null &&
              requestProvider.allRequests.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  requestProvider.errorMessage!,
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
                      'Tidak ada pesanan aktif saat ini.',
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
            for (final request in recentActive)
              NurseRequestCard(
                request: request,
                driver: requestProvider.findUserById(request.driverId),
                unit: requestProvider.findUnitById(request.unitId),
                onTap: () => onOpenDetail(request),
                onChatTap: request.status.isChatOpen
                    ? () => onOpenChat(
                          request,
                          requestProvider
                              .findUserById(request.driverId)
                              ?.fullName,
                        )
                    : null,
              ),
        ],
      ),
    );
  }
}

class _CategoryIconShortcut extends StatelessWidget {
  const _CategoryIconShortcut({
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
  final VoidCallback? onTap;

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

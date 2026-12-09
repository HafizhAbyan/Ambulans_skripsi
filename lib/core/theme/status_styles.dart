import 'package:flutter/material.dart';

import '../constants/app_enums.dart';

class StatusToken {
  const StatusToken({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
}

class StatusStyles {
  static StatusToken forRequestStatus(RequestStatus status) {
    return switch (status) {
      RequestStatus.pending => const StatusToken(
          backgroundColor: Color(0xFFFEF3C7),
          foregroundColor: Color(0xFFB45309),
          icon: Icons.hourglass_top_rounded,
        ),
      RequestStatus.assigned => const StatusToken(
          backgroundColor: Color(0xFFDBEAFE),
          foregroundColor: Color(0xFF1D4ED8),
          icon: Icons.assignment_ind_outlined,
        ),
      RequestStatus.onPickup => const StatusToken(
          backgroundColor: Color(0xFFE0E7FF),
          foregroundColor: Color(0xFF4338CA),
          icon: Icons.directions_car_outlined,
        ),
      RequestStatus.inTransit => const StatusToken(
          backgroundColor: Color(0xFFCFFAFE),
          foregroundColor: Color(0xFF0E7490),
          icon: Icons.local_shipping_outlined,
        ),
      RequestStatus.completed => const StatusToken(
          backgroundColor: Color(0xFFDCFCE7),
          foregroundColor: Color(0xFF15803D),
          icon: Icons.check_circle_outline,
        ),
      RequestStatus.rejected => const StatusToken(
          backgroundColor: Color(0xFFFEE2E2),
          foregroundColor: Color(0xFFB91C1C),
          icon: Icons.cancel_outlined,
        ),
      RequestStatus.cancelled => const StatusToken(
          backgroundColor: Color(0xFFF1F5F9),
          foregroundColor: Color(0xFF475569),
          icon: Icons.block_outlined,
        ),
    };
  }

  static StatusToken forPriorityLevel(AiPriorityLevel priority) {
    return switch (priority) {
      AiPriorityLevel.high => const StatusToken(
          backgroundColor: Color(0xFFFEE2E2),
          foregroundColor: Color(0xFFB91C1C),
          icon: Icons.priority_high_rounded,
        ),
      AiPriorityLevel.medium => const StatusToken(
          backgroundColor: Color(0xFFFEF3C7),
          foregroundColor: Color(0xFFB45309),
          icon: Icons.bolt_outlined,
        ),
      AiPriorityLevel.normal => const StatusToken(
          backgroundColor: Color(0xFFCCFBF1),
          foregroundColor: Color(0xFF0F766E),
          icon: Icons.schedule_outlined,
        ),
    };
  }

  static StatusToken forUnitStatus(AmbulanceUnitStatus status) {
    return switch (status) {
      AmbulanceUnitStatus.available => const StatusToken(
          backgroundColor: Color(0xFFDCFCE7),
          foregroundColor: Color(0xFF15803D),
          icon: Icons.check_circle_outline,
        ),
      AmbulanceUnitStatus.inUse => const StatusToken(
          backgroundColor: Color(0xFFCFFAFE),
          foregroundColor: Color(0xFF0E7490),
          icon: Icons.local_shipping_outlined,
        ),
      AmbulanceUnitStatus.maintenance => const StatusToken(
          backgroundColor: Color(0xFFFEF3C7),
          foregroundColor: Color(0xFFB45309),
          icon: Icons.build_outlined,
        ),
    };
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final token = StatusStyles.forRequestStatus(status);
    return _PillBadge(
      label: status.label,
      token: token,
    );
  }
}

class PriorityBadge extends StatelessWidget {
  const PriorityBadge({super.key, required this.priority});

  final AiPriorityLevel priority;

  @override
  Widget build(BuildContext context) {
    final token = StatusStyles.forPriorityLevel(priority);
    return _PillBadge(
      label: priority.label,
      token: token,
    );
  }
}

class UnitStatusBadge extends StatelessWidget {
  const UnitStatusBadge({super.key, required this.status});

  final AmbulanceUnitStatus status;

  @override
  Widget build(BuildContext context) {
    final token = StatusStyles.forUnitStatus(status);
    return _PillBadge(
      label: status.label,
      token: token,
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
    required this.label,
    required this.token,
  });

  final String label;
  final StatusToken token;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: token.backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(token.icon, size: 14, color: token.foregroundColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: token.foregroundColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

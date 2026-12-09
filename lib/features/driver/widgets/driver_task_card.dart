import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/ambulance_request.dart';
import '../../../data/models/ambulance_unit.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/ward.dart';

class DriverTaskCard extends StatelessWidget {
  const DriverTaskCard({
    super.key,
    required this.request,
    this.ward,
    this.nurse,
    this.unit,
    required this.onTap,
    this.onMapsTap,
    this.onChatTap,
  });

  final AmbulanceRequest request;
  final Ward? ward;
  final AppUser? nurse;
  final AmbulanceUnit? unit;
  final VoidCallback onTap;
  final VoidCallback? onMapsTap;
  final VoidCallback? onChatTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayTime = request.assignedAt ?? request.createdAt;
    final wardLabel = ward?.displayName ?? request.wardId;
    final nurseLabel = nurse?.fullName ?? 'Perawat Bangsal';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.requestCode,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  StatusBadge(status: request.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.serviceCategory.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormatter.formatDateTime(displayTime),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'No. RM: ${request.patientRefCode} • Bangsal: $wardLabel',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      request.destinationAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        [
                          nurseLabel,
                          if (unit != null)
                            '${unit!.plateNumber} (${unit!.vehicleType.label})',
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (request.aiRecommendation != null)
                    PriorityBadge(
                      priority: request.aiRecommendation!.priorityLevel,
                    )
                  else
                    const SizedBox.shrink(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (request.status.isChatOpen && onMapsTap != null)
                        TextButton.icon(
                          onPressed: onMapsTap,
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: const Text('Peta'),
                        ),
                      if (request.status.isChatOpen && onChatTap != null)
                        TextButton.icon(
                          onPressed: onChatTap,
                          icon: const Icon(Icons.chat_outlined, size: 18),
                          label: const Text('Chat'),
                        )
                      else
                        TextButton.icon(
                          onPressed: onTap,
                          icon:
                              const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text('Detail'),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

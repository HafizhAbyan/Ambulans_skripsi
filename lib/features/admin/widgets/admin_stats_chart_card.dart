import 'package:flutter/material.dart';

import '../../../core/constants/app_enums.dart';

enum _AdminChartMode { status, priority }

class AdminStatsChartCard extends StatefulWidget {
  const AdminStatsChartCard({
    super.key,
    required this.pendingCount,
    required this.inProgressCount,
    required this.completedCount,
    required this.rejectedOrCancelledCount,
    required this.countsByPriority,
  });

  final int pendingCount;
  final int inProgressCount;
  final int completedCount;
  final int rejectedOrCancelledCount;
  final Map<AiPriorityLevel, int> countsByPriority;

  @override
  State<AdminStatsChartCard> createState() => _AdminStatsChartCardState();
}

class _AdminStatsChartCardState extends State<AdminStatsChartCard> {
  _AdminChartMode _mode = _AdminChartMode.status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = _mode == _AdminChartMode.status
        ? [
            _BarEntry(
              label: 'Menunggu',
              count: widget.pendingCount,
              color: const Color(0xFFD97706),
            ),
            _BarEntry(
              label: 'Berjalan',
              count: widget.inProgressCount,
              color: const Color(0xFF0E7490),
            ),
            _BarEntry(
              label: 'Selesai',
              count: widget.completedCount,
              color: const Color(0xFF15803D),
            ),
            _BarEntry(
              label: 'Tolak/Batal',
              count: widget.rejectedOrCancelledCount,
              color: const Color(0xFFB91C1C),
            ),
          ]
        : [
            _BarEntry(
              label: 'Tinggi',
              count: widget.countsByPriority[AiPriorityLevel.high] ?? 0,
              color: const Color(0xFFB91C1C),
            ),
            _BarEntry(
              label: 'Sedang',
              count: widget.countsByPriority[AiPriorityLevel.medium] ?? 0,
              color: const Color(0xFFD97706),
            ),
            _BarEntry(
              label: 'Reguler',
              count: widget.countsByPriority[AiPriorityLevel.normal] ?? 0,
              color: const Color(0xFF0F766E),
            ),
          ];

    final maxCount = entries.fold<int>(
      1,
      (prev, element) => element.count > prev ? element.count : prev,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ringkasan Operasional',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SegmentedButton<_AdminChartMode>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: _AdminChartMode.status,
                      label: Text('Operasi'),
                    ),
                    ButtonSegment(
                      value: _AdminChartMode.priority,
                      label: Text('Prioritas AI'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selection) {
                    setState(() => _mode = selection.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < entries.length; i++) ...[
              _HorizontalBarRow(
                entry: entries[i],
                maxCount: maxCount,
              ),
              if (i < entries.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _BarEntry {
  const _BarEntry({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;
}

class _HorizontalBarRow extends StatelessWidget {
  const _HorizontalBarRow({
    required this.entry,
    required this.maxCount,
  });

  final _BarEntry entry;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = entry.count == 0 ? 0.0 : (entry.count / maxCount).clamp(0.06, 1.0);

    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(
            entry.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                decoration: BoxDecoration(
                  color: entry.color,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 24,
          child: Text(
            entry.count.toString(),
            textAlign: TextAlign.end,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: entry.color,
            ),
          ),
        ),
      ],
    );
  }
}

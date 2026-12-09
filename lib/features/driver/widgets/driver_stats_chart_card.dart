import 'package:flutter/material.dart';

import '../../../core/constants/app_enums.dart';

enum _DriverChartMode { status, category }

class DriverStatsChartCard extends StatefulWidget {
  const DriverStatsChartCard({
    super.key,
    required this.assignedCount,
    required this.onPickupCount,
    required this.inTransitCount,
    required this.completedCount,
    required this.countsByCategory,
  });

  final int assignedCount;
  final int onPickupCount;
  final int inTransitCount;
  final int completedCount;
  final Map<ServiceCategory, int> countsByCategory;

  @override
  State<DriverStatsChartCard> createState() => _DriverStatsChartCardState();
}

class _DriverStatsChartCardState extends State<DriverStatsChartCard> {
  _DriverChartMode _mode = _DriverChartMode.status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = _mode == _DriverChartMode.status
        ? [
            _BarEntry(
              label: 'Ditugaskan',
              count: widget.assignedCount,
              color: const Color(0xFF1D4ED8),
            ),
            _BarEntry(
              label: 'Penjemputan',
              count: widget.onPickupCount,
              color: const Color(0xFF4338CA),
            ),
            _BarEntry(
              label: 'Perjalanan',
              count: widget.inTransitCount,
              color: const Color(0xFF0E7490),
            ),
            _BarEntry(
              label: 'Selesai',
              count: widget.completedCount,
              color: const Color(0xFF15803D),
            ),
          ]
        : [
            _BarEntry(
              label: 'Rawat Inap',
              count: widget.countsByCategory[ServiceCategory.discharge] ?? 0,
              color: const Color(0xFF0F766E),
            ),
            _BarEntry(
              label: 'Jenazah',
              count: widget.countsByCategory[ServiceCategory.deceased] ?? 0,
              color: const Color(0xFF475569),
            ),
            _BarEntry(
              label: 'Rujukan VIP',
              count: widget.countsByCategory[ServiceCategory.vipReferral] ?? 0,
              color: const Color(0xFF0369A1),
            ),
            _BarEntry(
              label: 'Khusus',
              count: widget.countsByCategory[ServiceCategory.special] ?? 0,
              color: const Color(0xFFD97706),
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
                    'Ringkasan Tugas',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SegmentedButton<_DriverChartMode>(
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
                      value: _DriverChartMode.status,
                      label: Text('Status'),
                    ),
                    ButtonSegment(
                      value: _DriverChartMode.category,
                      label: Text('Kategori'),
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
    final ratio =
        entry.count == 0 ? 0.0 : (entry.count / maxCount).clamp(0.06, 1.0);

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

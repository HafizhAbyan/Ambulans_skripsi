import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_request.dart';
import '../admin_provider.dart';
import '../widgets/admin_request_card.dart';

class AdminOperationsTab extends StatefulWidget {
  const AdminOperationsTab({
    super.key,
    required this.onRefresh,
    required this.onOpenDetail,
  });

  final Future<void> Function() onRefresh;
  final ValueChanged<AmbulanceRequest> onOpenDetail;

  @override
  State<AdminOperationsTab> createState() => _AdminOperationsTabState();
}

class _AdminOperationsTabState extends State<AdminOperationsTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _shortCategoryLabel(ServiceCategory category) {
    return switch (category) {
      ServiceCategory.discharge => 'Rawat Inap',
      ServiceCategory.deceased => 'Jenazah',
      ServiceCategory.vipReferral => 'Rujukan VIP',
      ServiceCategory.special => 'Kondisi Khusus',
    };
  }

  Future<void> _showFilterBottomSheet(BuildContext context) async {
    final provider = context.read<AdminProvider>();
    ServiceCategory? draftCategory = provider.requestCategoryFilter;
    AiPriorityLevel? draftPriority = provider.requestPriorityFilter;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return StatefulBuilder(
          builder: (context, setModalState) {
            final matchingCount = provider.countMatchingRequests(
              categoryFilter: draftCategory,
              priorityFilter: draftPriority,
            );

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Filter Operasional',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Prioritas AI',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Semua Prioritas'),
                          selected: draftPriority == null,
                          onSelected: (_) {
                            setModalState(() => draftPriority = null);
                          },
                        ),
                        for (final priority in AiPriorityLevel.values)
                          ChoiceChip(
                            label: Text(priority.label),
                            selected: draftPriority == priority,
                            onSelected: (_) {
                              setModalState(() => draftPriority = priority);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Kategori Layanan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Semua Kategori'),
                          selected: draftCategory == null,
                          onSelected: (_) {
                            setModalState(() => draftCategory = null);
                          },
                        ),
                        for (final category in ServiceCategory.values)
                          ChoiceChip(
                            label: Text(_shortCategoryLabel(category)),
                            selected: draftCategory == category,
                            onSelected: (_) {
                              setModalState(() => draftCategory = category);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setModalState(() {
                                draftCategory = null;
                                draftPriority = null;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: () {
                              provider.setSecondaryFilters(
                                category: draftCategory,
                                priority: draftPriority,
                              );
                              Navigator.of(sheetContext).pop();
                            },
                            child: Text('Tampilkan $matchingCount Pesanan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final requests = provider.filteredRequests;
    final theme = Theme.of(context);
    final secondaryCount = provider.activeSecondaryFilterCount;
    final hasSecondaryFilter = secondaryCount > 0;

    if (_searchController.text != provider.requestSearchQuery) {
      _searchController.value = TextEditingValue(
        text: provider.requestSearchQuery,
        selection: TextSelection.collapsed(
          offset: provider.requestSearchQuery.length,
        ),
      );
    }

    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: const BorderSide(color: AppTheme.subtleBorder),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Operasional & Antrean'),
      ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari kode, No. RM, bangsal, supir, atau pelat...',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: pillBorder,
                enabledBorder: pillBorder,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryColor,
                    width: 1.5,
                  ),
                ),
                suffixIcon: provider.requestSearchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          provider.setRequestSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: provider.setRequestSearchQuery,
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    backgroundColor: hasSecondaryFilter
                        ? const Color(0xFFCCFBF1)
                        : Colors.white,
                    side: BorderSide(
                      color: hasSecondaryFilter
                          ? AppTheme.primaryColor
                          : AppTheme.subtleBorder,
                    ),
                    avatar: Icon(
                      Icons.tune,
                      size: 18,
                      color: hasSecondaryFilter
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimary,
                    ),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Filter',
                          style: TextStyle(
                            color: hasSecondaryFilter
                                ? AppTheme.primaryColor
                                : AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (hasSecondaryFilter) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$secondaryCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    onPressed: () => _showFilterBottomSheet(context),
                  ),
                  const SizedBox(width: 8),
                  for (final filter in AdminRequestStatusFilter.values) ...[
                    ChoiceChip(
                      label: Text(
                        filter == AdminRequestStatusFilter.pending &&
                                provider.pendingCount > 0
                            ? '${filter.label} (${provider.pendingCount})'
                            : filter.label,
                      ),
                      selected: provider.requestStatusFilter == filter,
                      onSelected: (_) => provider.setRequestStatusFilter(filter),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (provider.isLoading && provider.allRequests.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (requests.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off_outlined,
                        size: 40,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tidak ada permintaan atau operasi yang sesuai filter.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.resetRequestFilters();
                        },
                        child: const Text('Reset Filter'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final request in requests)
                AdminRequestCard(
                  request: request,
                  ward: provider.findWardById(request.wardId),
                  driver: provider.findUserById(request.driverId),
                  unit: provider.findUnitById(request.unitId),
                  recommendedDriver: provider.findUserById(
                    request.aiRecommendation?.recommendedDriverId,
                  ),
                  onTap: () => widget.onOpenDetail(request),
                ),
          ],
        ),
      ),
    );
  }
}

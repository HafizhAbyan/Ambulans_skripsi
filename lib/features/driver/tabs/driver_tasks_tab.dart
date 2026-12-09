import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_request.dart';
import '../driver_task_provider.dart';
import '../widgets/driver_task_card.dart';

class DriverTasksTab extends StatefulWidget {
  const DriverTasksTab({
    super.key,
    required this.onRefresh,
    required this.onOpenDetail,
    required this.onOpenMaps,
    required this.onOpenChat,
  });

  final Future<void> Function() onRefresh;
  final ValueChanged<AmbulanceRequest> onOpenDetail;
  final ValueChanged<AmbulanceRequest> onOpenMaps;
  final void Function(AmbulanceRequest, String?) onOpenChat;

  @override
  State<DriverTasksTab> createState() => _DriverTasksTabState();
}

class _DriverTasksTabState extends State<DriverTasksTab> {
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

  String _shortPriorityLabel(AiPriorityLevel priority) {
    return switch (priority) {
      AiPriorityLevel.high => 'Tinggi',
      AiPriorityLevel.medium => 'Sedang',
      AiPriorityLevel.normal => 'Reguler',
    };
  }

  Future<void> _showFilterBottomSheet(BuildContext context) async {
    final provider = context.read<DriverTaskProvider>();
    ServiceCategory? draftCategory = provider.categoryFilter;
    AiPriorityLevel? draftPriority = provider.priorityFilter;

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
            final matchingCount = provider.countMatching(
              category: draftCategory,
              priority: draftPriority,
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
                      'Filter Tugas',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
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
                    const SizedBox(height: 16),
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
                            label: Text(_shortPriorityLabel(priority)),
                            selected: draftPriority == priority,
                            onSelected: (_) {
                              setModalState(() => draftPriority = priority);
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
                            child: Text('Tampilkan $matchingCount Tugas'),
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
    final provider = context.watch<DriverTaskProvider>();
    final tasks = provider.filteredTasks;
    final theme = Theme.of(context);
    final secondaryCount = provider.activeSecondaryFilterCount;

    if (_searchController.text != provider.searchQuery) {
      _searchController.value = TextEditingValue(
        text: provider.searchQuery,
        selection: TextSelection.collapsed(
          offset: provider.searchQuery.length,
        ),
      );
    }

    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: const BorderSide(color: AppTheme.subtleBorder),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Tugas'),
      ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari kode, No. RM, bangsal, atau tujuan...',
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
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: provider.setSearchQuery,
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    backgroundColor: secondaryCount > 0
                        ? const Color(0xFFCCFBF1)
                        : Colors.white,
                    side: BorderSide(
                      color: secondaryCount > 0
                          ? AppTheme.primaryColor
                          : AppTheme.subtleBorder,
                    ),
                    avatar: Icon(
                      Icons.tune,
                      size: 18,
                      color: secondaryCount > 0
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimary,
                    ),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Filter',
                          style: TextStyle(
                            color: secondaryCount > 0
                                ? AppTheme.primaryColor
                                : AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (secondaryCount > 0) ...[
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
                              secondaryCount.toString(),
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
                  for (final filter in DriverTaskStatusFilter.values) ...[
                    ChoiceChip(
                      label: Text(filter.label),
                      selected: provider.statusFilter == filter,
                      onSelected: (_) => provider.setStatusFilter(filter),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (provider.isLoading && provider.allTasks.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (tasks.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.assignment_outlined,
                        size: 40,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tidak ada tugas yang sesuai dengan pencarian atau filter.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.resetFilters();
                        },
                        child: const Text('Reset Filter'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final task in tasks)
                DriverTaskCard(
                  request: task,
                  ward: provider.findWardById(task.wardId),
                  nurse: provider.findUserById(task.nurseId),
                  unit: provider.findUnitById(task.unitId),
                  onTap: () => widget.onOpenDetail(task),
                  onMapsTap: () => widget.onOpenMaps(task),
                  onChatTap: task.status.isChatOpen
                      ? () {
                          final ward = provider.findWardById(task.wardId);
                          final nurse = provider.findUserById(task.nurseId);
                          final label = ward != null && nurse != null
                              ? '${ward.name} (${nurse.fullName})'
                              : (ward?.displayName ?? nurse?.fullName);
                          widget.onOpenChat(task, label);
                        }
                      : null,
                ),
          ],
        ),
      ),
    );
  }
}

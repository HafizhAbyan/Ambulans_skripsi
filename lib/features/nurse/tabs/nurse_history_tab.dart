import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_request.dart';
import '../../auth/auth_provider.dart';
import '../nurse_request_provider.dart';
import '../widgets/nurse_request_card.dart';

class NurseHistoryTab extends StatefulWidget {
  const NurseHistoryTab({
    super.key,
    required this.onRefresh,
    required this.onCreateRequest,
    required this.onOpenDetail,
    required this.onOpenChat,
  });

  final Future<void> Function() onRefresh;
  final ValueChanged<ServiceCategory?> onCreateRequest;
  final ValueChanged<AmbulanceRequest> onOpenDetail;
  final void Function(AmbulanceRequest, String?) onOpenChat;

  @override
  State<NurseHistoryTab> createState() => _NurseHistoryTabState();
}

class _NurseHistoryTabState extends State<NurseHistoryTab> {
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

  int _computeMatchingCount(
    NurseRequestProvider provider,
    ServiceCategory? draftCategory,
  ) {
    final query = provider.searchQuery.trim().toLowerCase();
    return provider.allRequests.where((r) {
      final matchesStatus = switch (provider.historyStatusFilter) {
        NurseHistoryStatusFilter.all => true,
        NurseHistoryStatusFilter.pending => r.status == RequestStatus.pending,
        NurseHistoryStatusFilter.inProgress => r.status.isChatOpen,
        NurseHistoryStatusFilter.completed =>
          r.status == RequestStatus.completed,
        NurseHistoryStatusFilter.rejected => r.status == RequestStatus.rejected,
        NurseHistoryStatusFilter.cancelled =>
          r.status == RequestStatus.cancelled,
      };
      if (!matchesStatus) return false;
      if (draftCategory != null && r.serviceCategory != draftCategory) {
        return false;
      }
      if (query.isNotEmpty) {
        final inCode = r.requestCode.toLowerCase().contains(query);
        final inPatient = r.patientRefCode.toLowerCase().contains(query);
        final inDestination =
            r.destinationAddress.toLowerCase().contains(query);
        if (!inCode && !inPatient && !inDestination) return false;
      }
      return true;
    }).length;
  }

  Future<void> _showFilterBottomSheet(BuildContext context) async {
    final provider = context.read<NurseRequestProvider>();
    ServiceCategory? draftCategory = provider.historyCategoryFilter;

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
            final matchingCount = _computeMatchingCount(
              provider,
              draftCategory,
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
                      'Filter Riwayat',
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
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setModalState(() => draftCategory = null);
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
                              provider.setHistoryCategoryFilter(draftCategory);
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
    final ward = context.watch<AuthProvider>().currentWard;
    final provider = context.watch<NurseRequestProvider>();
    final requests = provider.filteredHistoryRequests;
    final theme = Theme.of(context);
    final hasSecondaryFilter = provider.historyCategoryFilter != null;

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
        title: const Text('Riwayat Pesanan'),
      ),
      floatingActionButton: ward == null
          ? null
          : FloatingActionButton(
              tooltip: 'Buat Request',
              onPressed: () => widget.onCreateRequest(null),
              child: const Icon(Icons.add),
            ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari kode, No. RM, atau tujuan...',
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
                            child: const Text(
                              '1',
                              style: TextStyle(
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
                  for (final filter in NurseHistoryStatusFilter.values) ...[
                    ChoiceChip(
                      label: Text(filter.label),
                      selected: provider.historyStatusFilter == filter,
                      onSelected: (_) =>
                          provider.setHistoryStatusFilter(filter),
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
                        'Tidak ada pesanan yang sesuai dengan pencarian atau filter.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.resetHistoryFilters();
                        },
                        child: const Text('Reset Filter'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final request in requests)
                NurseRequestCard(
                  request: request,
                  driver: provider.findUserById(request.driverId),
                  unit: provider.findUnitById(request.unitId),
                  onTap: () => widget.onOpenDetail(request),
                  onChatTap: request.status.isChatOpen
                      ? () => widget.onOpenChat(
                            request,
                            provider.findUserById(request.driverId)?.fullName,
                          )
                      : null,
                ),
          ],
        ),
      ),
    );
  }
}

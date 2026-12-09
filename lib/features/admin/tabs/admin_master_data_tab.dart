import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_styles.dart';
import '../../../data/models/ambulance_unit.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/ward.dart';
import '../../auth/auth_provider.dart';
import '../admin_provider.dart';
import '../widgets/master_data_form_sheets.dart';

class AdminMasterDataTab extends StatefulWidget {
  const AdminMasterDataTab({
    super.key,
    required this.onRefresh,
  });

  final Future<void> Function() onRefresh;

  @override
  State<AdminMasterDataTab> createState() => _AdminMasterDataTabState();
}

class _AdminMasterDataTabState extends State<AdminMasterDataTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCreateForm(BuildContext context, AdminMasterSegment segment) {
    switch (segment) {
      case AdminMasterSegment.users:
        showUserFormSheet(context);
      case AdminMasterSegment.wards:
        showWardFormSheet(context);
      case AdminMasterSegment.units:
        showUnitFormSheet(context);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context, {
    required String title,
    required String message,
    required Future<bool> Function() onConfirm,
    required String successMessage,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final provider = context.read<AdminProvider>();
    final ok = await onConfirm();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? successMessage : (provider.errorMessage ?? 'Gagal menghapus data.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final currentUserId = context.watch<AuthProvider>().currentUser?.id ?? '';
    final segment = provider.masterSegment;

    if (_searchController.text != provider.masterSearchQuery) {
      _searchController.value = TextEditingValue(
        text: provider.masterSearchQuery,
        selection: TextSelection.collapsed(
          offset: provider.masterSearchQuery.length,
        ),
      );
    }

    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: const BorderSide(color: AppTheme.subtleBorder),
    );

    final segmentCounts = {
      AdminMasterSegment.users: provider.allUsers.length,
      AdminMasterSegment.wards: provider.allWards.length,
      AdminMasterSegment.units: provider.allUnits.length,
    };

    final fabTooltip = switch (segment) {
      AdminMasterSegment.users => 'Tambah Akun User',
      AdminMasterSegment.wards => 'Tambah Kamar/Bangsal',
      AdminMasterSegment.units => 'Tambah Unit Ambulans',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Data RSUD'),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: fabTooltip,
        onPressed: () => _openCreateForm(context, segment),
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
                hintText: switch (segment) {
                  AdminMasterSegment.users => 'Cari nama, username, atau peran...',
                  AdminMasterSegment.wards => 'Cari nama bangsal, gedung, atau lantai...',
                  AdminMasterSegment.units => 'Cari nomor polisi, tipe, atau status...',
                },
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
                suffixIcon: provider.masterSearchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          provider.setMasterSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: provider.setMasterSearchQuery,
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in AdminMasterSegment.values) ...[
                    ChoiceChip(
                      label: Text('${item.label} (${segmentCounts[item] ?? 0})'),
                      selected: segment == item,
                      onSelected: (_) => provider.setMasterSegment(item),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (provider.isLoading &&
                provider.allUsers.isEmpty &&
                provider.allWards.isEmpty &&
                provider.allUnits.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              switch (segment) {
                AdminMasterSegment.users => _buildUsersList(
                    context,
                    provider,
                    provider.filteredUsers,
                    currentUserId,
                  ),
                AdminMasterSegment.wards => _buildWardsList(
                    context,
                    provider,
                    provider.filteredWards,
                  ),
                AdminMasterSegment.units => _buildUnitsList(
                    context,
                    provider,
                    provider.filteredUnits,
                  ),
              },
          ],
        ),
      ),
    );
  }

  Widget _buildUsersList(
    BuildContext context,
    AdminProvider provider,
    List<AppUser> users,
    String currentUserId,
  ) {
    if (users.isEmpty) {
      return const _EmptyMasterCard(
        message: 'Belum ada data akun pengguna yang sesuai pencarian.',
      );
    }

    final theme = Theme.of(context);
    return Column(
      children: users.map((user) {
        final ward = provider.findWardById(user.wardId);
        final isSelf = user.id == currentUserId;
        final subtitleParts = <String>[
          '@${user.username}',
          user.role.label,
          if (user.role == UserRole.nurse && ward != null) ward.name,
          if (user.role == UserRole.driver)
            '${user.isAvailable ? 'Siap Bertugas' : 'Tidak Bertugas'} • ${user.todayTripCount} trip',
        ];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: user.isActive
                      ? const Color(0xFFCCFBF1)
                      : const Color(0xFFF1F5F9),
                  child: Icon(
                    switch (user.role) {
                      UserRole.nurse => Icons.local_hospital_outlined,
                      UserRole.admin => Icons.admin_panel_settings_outlined,
                      UserRole.driver => Icons.local_shipping_outlined,
                    },
                    color: user.isActive
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            user.fullName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          _SoftTag(
                            label: user.isActive ? 'Aktif' : 'Nonaktif',
                            backgroundColor: user.isActive
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEE2E2),
                            foregroundColor: user.isActive
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB91C1C),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitleParts.join(' • '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menu Aksi',
                  onSelected: (action) {
                    if (action == 'edit') {
                      showUserFormSheet(context, existingUser: user);
                    } else if (action == 'delete') {
                      _confirmDelete(
                        context,
                        title: 'Hapus Akun Pengguna?',
                        message:
                            'Akun "${user.fullName}" (@${user.username}) akan dihapus permanen.',
                        onConfirm: () => provider.deleteUser(
                          id: user.id,
                          currentAdminId: currentUserId,
                        ),
                        successMessage:
                            'Akun ${user.fullName} berhasil dihapus.',
                      );
                    }
                  },
                  itemBuilder: (menuContext) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    if (!isSelf)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, size: 18, color: Color(0xFFB91C1C)),
                            SizedBox(width: 8),
                            Text(
                              'Hapus',
                              style: TextStyle(color: Color(0xFFB91C1C)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWardsList(
    BuildContext context,
    AdminProvider provider,
    List<Ward> wards,
  ) {
    if (wards.isEmpty) {
      return const _EmptyMasterCard(
        message: 'Belum ada data kamar/bangsal yang sesuai pencarian.',
      );
    }

    final theme = Theme.of(context);
    return Column(
      children: wards.map((ward) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE0F2FE),
                  child: Icon(Icons.bed_outlined, color: Color(0xFF0369A1)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ward.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ward.building} • ${ward.floor}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menu Aksi',
                  onSelected: (action) {
                    if (action == 'edit') {
                      showWardFormSheet(context, existingWard: ward);
                    } else if (action == 'delete') {
                      _confirmDelete(
                        context,
                        title: 'Hapus Kamar / Bangsal?',
                        message:
                            'Bangsal "${ward.displayName}" akan dihapus dari master data.',
                        onConfirm: () => provider.deleteWard(ward.id),
                        successMessage:
                            'Bangsal ${ward.name} berhasil dihapus.',
                      );
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Color(0xFFB91C1C)),
                          SizedBox(width: 8),
                          Text(
                            'Hapus',
                            style: TextStyle(color: Color(0xFFB91C1C)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildUnitsList(
    BuildContext context,
    AdminProvider provider,
    List<AmbulanceUnit> units,
  ) {
    if (units.isEmpty) {
      return const _EmptyMasterCard(
        message: 'Belum ada data unit ambulans yang sesuai pencarian.',
      );
    }

    final theme = Theme.of(context);
    return Column(
      children: units.map((unit) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFDCFCE7),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    color: Color(0xFF15803D),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            unit.plateNumber,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          UnitStatusBadge(status: unit.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        unit.vehicleType.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menu Aksi',
                  onSelected: (action) {
                    if (action == 'edit') {
                      showUnitFormSheet(context, existingUnit: unit);
                    } else if (action == 'delete') {
                      _confirmDelete(
                        context,
                        title: 'Hapus Unit Ambulans?',
                        message:
                            'Unit "${unit.plateNumber}" akan dihapus dari daftar armada.',
                        onConfirm: () => provider.deleteUnit(unit.id),
                        successMessage:
                            'Unit ${unit.plateNumber} berhasil dihapus.',
                      );
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Color(0xFFB91C1C)),
                          SizedBox(width: 8),
                          Text(
                            'Hapus',
                            style: TextStyle(color: Color(0xFFB91C1C)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _SoftTag extends StatelessWidget {
  const _SoftTag({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foregroundColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyMasterCard extends StatelessWidget {
  const _EmptyMasterCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 40,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

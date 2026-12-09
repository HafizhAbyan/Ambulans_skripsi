import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ambulance_unit.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/ward.dart';
import '../admin_provider.dart';

Future<void> showUserFormSheet(
  BuildContext context, {
  AppUser? existingUser,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _UserFormSheet(existingUser: existingUser),
  );
}

Future<void> showWardFormSheet(
  BuildContext context, {
  Ward? existingWard,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _WardFormSheet(existingWard: existingWard),
  );
}

Future<void> showUnitFormSheet(
  BuildContext context, {
  AmbulanceUnit? existingUnit,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _UnitFormSheet(existingUnit: existingUnit),
  );
}

class _UserFormSheet extends StatefulWidget {
  const _UserFormSheet({this.existingUser});

  final AppUser? existingUser;

  @override
  State<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends State<_UserFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _passwordController;

  late UserRole _role;
  String? _wardId;
  late bool _isActive;
  late bool _isAvailable;

  bool get _isEditing => widget.existingUser != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingUser;
    _usernameController = TextEditingController(text: existing?.username ?? '');
    _fullNameController = TextEditingController(text: existing?.fullName ?? '');
    _passwordController = TextEditingController();
    _role = existing?.role ?? UserRole.nurse;
    _wardId = existing?.wardId;
    _isActive = existing?.isActive ?? true;
    _isAvailable = existing?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<AdminProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final bool ok;
    if (_isEditing) {
      ok = await provider.updateUser(
        id: widget.existingUser!.id,
        fullName: _fullNameController.text,
        role: _role,
        wardId: _role == UserRole.nurse ? _wardId : null,
        isAvailable: _role == UserRole.driver ? _isAvailable : true,
        isActive: _isActive,
        newPassword: _passwordController.text.isEmpty
            ? null
            : _passwordController.text,
      );
    } else {
      ok = await provider.createUser(
        username: _usernameController.text,
        password: _passwordController.text,
        fullName: _fullNameController.text,
        role: _role,
        wardId: _role == UserRole.nurse ? _wardId : null,
        isAvailable: _role == UserRole.driver ? _isAvailable : true,
        isActive: _isActive,
      );
    }

    if (!mounted) return;
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Data pengguna berhasil diperbarui.'
                : 'Akun pengguna baru berhasil ditambahkan.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal menyimpan data pengguna.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final wards = provider.allWards;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    if (_role == UserRole.nurse &&
        (_wardId == null || !wards.any((w) => w.id == _wardId)) &&
        wards.isNotEmpty) {
      _wardId = wards.first.id;
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Edit Akun Pengguna' : 'Tambah Akun Pengguna',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _usernameController,
                  enabled: !_isEditing,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    hintText: 'Contoh: perawat_mawar',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.length < 4) {
                      return 'Username minimal 4 karakter.';
                    }
                    if (trimmed.contains(' ')) {
                      return 'Username tidak boleh mengandung spasi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Contoh: Ns. Rina Kusuma (Bangsal Mawar)',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama lengkap wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<UserRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(
                    labelText: 'Peran (Role)',
                    prefixIcon: Icon(Icons.security_outlined),
                  ),
                  items: UserRole.values
                      .map(
                        (role) => DropdownMenuItem<UserRole>(
                          value: role,
                          child: Text(role.label),
                        ),
                      )
                      .toList(),
                  onChanged: provider.isSubmitting
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _role = value);
                        },
                ),
                if (_role == UserRole.nurse) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _wardId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kamar / Bangsal Terhubung',
                      prefixIcon: Icon(Icons.bed_outlined),
                    ),
                    items: wards
                        .map(
                          (ward) => DropdownMenuItem<String>(
                            value: ward.id,
                            child: Text(
                              ward.displayName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    validator: (value) {
                      if (_role == UserRole.nurse &&
                          (value == null || value.isEmpty)) {
                        return 'Pilih kamar/bangsal untuk akun perawat.';
                      }
                      return null;
                    },
                    onChanged: provider.isSubmitting
                        ? null
                        : (value) => setState(() => _wardId = value),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _isEditing
                        ? 'Kata Sandi Baru (Opsional)'
                        : 'Kata Sandi Awal',
                    hintText: 'Minimal 6 karakter',
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    final text = value ?? '';
                    if (!_isEditing && text.length < 6) {
                      return 'Kata sandi minimal 6 karakter.';
                    }
                    if (_isEditing && text.isNotEmpty && text.length < 6) {
                      return 'Kata sandi baru minimal 6 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Akun Aktif'),
                  subtitle: const Text(
                    'Pengguna nonaktif tidak dapat masuk ke aplikasi',
                  ),
                  value: _isActive,
                  onChanged: provider.isSubmitting
                      ? null
                      : (value) => setState(() => _isActive = value),
                ),
                if (_role == UserRole.driver)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Status Siap Bertugas'),
                    subtitle: const Text(
                      'Tandai jika supir siap menerima penugasan',
                    ),
                    value: _isAvailable,
                    onChanged: provider.isSubmitting
                        ? null
                        : (value) => setState(() => _isAvailable = value),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: provider.isSubmitting ? null : _submit,
                  child: Text(
                    provider.isSubmitting
                        ? 'Menyimpan...'
                        : (_isEditing ? 'Simpan Perubahan' : 'Tambah Akun'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WardFormSheet extends StatefulWidget {
  const _WardFormSheet({this.existingWard});

  final Ward? existingWard;

  @override
  State<_WardFormSheet> createState() => _WardFormSheetState();
}

class _WardFormSheetState extends State<_WardFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _buildingController;
  late final TextEditingController _floorController;

  bool get _isEditing => widget.existingWard != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingWard;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _buildingController = TextEditingController(text: existing?.building ?? '');
    _floorController = TextEditingController(text: existing?.floor ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _buildingController.dispose();
    _floorController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<AdminProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final bool ok;
    if (_isEditing) {
      ok = await provider.updateWard(
        id: widget.existingWard!.id,
        name: _nameController.text,
        floor: _floorController.text,
        building: _buildingController.text,
      );
    } else {
      ok = await provider.createWard(
        name: _nameController.text,
        floor: _floorController.text,
        building: _buildingController.text,
      );
    }

    if (!mounted) return;
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Data kamar/bangsal berhasil diperbarui.'
                : 'Kamar/bangsal baru berhasil ditambahkan.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal menyimpan data kamar/bangsal.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Edit Kamar / Bangsal' : 'Tambah Kamar / Bangsal',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kamar / Bangsal',
                    hintText: 'Contoh: Bangsal Kenanga',
                    prefixIcon: Icon(Icons.bed_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama kamar/bangsal wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _buildingController,
                  decoration: const InputDecoration(
                    labelText: 'Gedung',
                    hintText: 'Contoh: Gedung B',
                    prefixIcon: Icon(Icons.apartment_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama gedung wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _floorController,
                  decoration: const InputDecoration(
                    labelText: 'Lantai',
                    hintText: 'Contoh: Lt. 2',
                    prefixIcon: Icon(Icons.layers_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informasi lantai wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: provider.isSubmitting ? null : _submit,
                  child: Text(
                    provider.isSubmitting
                        ? 'Menyimpan...'
                        : (_isEditing ? 'Simpan Perubahan' : 'Tambah Bangsal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnitFormSheet extends StatefulWidget {
  const _UnitFormSheet({this.existingUnit});

  final AmbulanceUnit? existingUnit;

  @override
  State<_UnitFormSheet> createState() => _UnitFormSheetState();
}

class _UnitFormSheetState extends State<_UnitFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _plateController;
  late AmbulanceVehicleType _vehicleType;
  late AmbulanceUnitStatus _status;

  bool get _isEditing => widget.existingUnit != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingUnit;
    _plateController = TextEditingController(text: existing?.plateNumber ?? '');
    _vehicleType = existing?.vehicleType ?? AmbulanceVehicleType.transport;
    _status = existing?.status ?? AmbulanceUnitStatus.available;
  }

  @override
  void dispose() {
    _plateController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<AdminProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final bool ok;
    if (_isEditing) {
      ok = await provider.updateUnit(
        id: widget.existingUnit!.id,
        plateNumber: _plateController.text,
        vehicleType: _vehicleType,
        status: _status,
      );
    } else {
      ok = await provider.createUnit(
        plateNumber: _plateController.text,
        vehicleType: _vehicleType,
        status: _status,
      );
    }

    if (!mounted) return;
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Data unit ambulans berhasil diperbarui.'
                : 'Unit ambulans baru berhasil ditambahkan.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal menyimpan data unit ambulans.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Edit Unit Ambulans' : 'Tambah Unit Ambulans',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _plateController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Polisi / Pelat',
                    hintText: 'Contoh: B 1905 RSU',
                    prefixIcon: Icon(Icons.directions_car_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nomor polisi unit wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AmbulanceVehicleType>(
                  initialValue: _vehicleType,
                  decoration: const InputDecoration(
                    labelText: 'Tipe Ambulans',
                    prefixIcon: Icon(Icons.local_shipping_outlined),
                  ),
                  items: AmbulanceVehicleType.values
                      .map(
                        (type) => DropdownMenuItem<AmbulanceVehicleType>(
                          value: type,
                          child: Text(type.label),
                        ),
                      )
                      .toList(),
                  onChanged: provider.isSubmitting
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _vehicleType = value);
                        },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AmbulanceUnitStatus>(
                  initialValue: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status Operasional Unit',
                    prefixIcon: Icon(Icons.build_circle_outlined),
                  ),
                  items: AmbulanceUnitStatus.values
                      .map(
                        (status) => DropdownMenuItem<AmbulanceUnitStatus>(
                          value: status,
                          child: Text(status.label),
                        ),
                      )
                      .toList(),
                  onChanged: provider.isSubmitting
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _status = value);
                        },
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: provider.isSubmitting ? null : _submit,
                  child: Text(
                    provider.isSubmitting
                        ? 'Menyimpan...'
                        : (_isEditing ? 'Simpan Perubahan' : 'Tambah Unit'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import '../../core/constants/app_enums.dart';
import '../datasources/supabase_data_source.dart';
import '../models/ambulance_unit.dart';
import '../models/app_user.dart';
import '../models/ward.dart';
import 'admin_repository.dart';

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository({required this.dataSource});

  final SupabaseDataSource dataSource;

  static final List<String> _terminalStatuses = [
    RequestStatus.completed.apiValue,
    RequestStatus.rejected.apiValue,
    RequestStatus.cancelled.apiValue,
  ];

  @override
  Future<List<AppUser>> getUsers({UserRole? role}) async {
    var query = dataSource.client
        .from('users')
        .select(SupabaseDataSource.userPublicColumns);
    if (role != null) {
      query = query.eq('role', role.apiValue);
    }
    final rows = await query.order('full_name', ascending: true);
    final items = (rows as List<dynamic>)
        .map((row) => AppUser.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);

    if (role == null) {
      dataSource.cacheUsers(items);
    }
    return items;
  }

  @override
  Future<AppUser> createUser({
    required String username,
    required String password,
    required String fullName,
    required UserRole role,
    String? wardId,
    bool isAvailable = true,
    bool isActive = true,
  }) async {
    final trimmedUsername = username.trim();
    final trimmedName = fullName.trim();

    if (trimmedUsername.length < 4) {
      throw ArgumentError('Username minimal 4 karakter.');
    }
    if (trimmedUsername.contains(' ')) {
      throw ArgumentError('Username tidak boleh mengandung spasi.');
    }

    final existingByUsername = await dataSource.client
        .from('users')
        .select('id')
        .ilike('username', trimmedUsername)
        .maybeSingle();
    if (existingByUsername != null) {
      throw StateError('Username "$trimmedUsername" sudah digunakan.');
    }

    if (password.length < 6) {
      throw ArgumentError('Kata sandi minimal 6 karakter.');
    }
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi.');
    }

    if (role == UserRole.nurse) {
      if (wardId == null || !await _wardExists(wardId)) {
        throw ArgumentError(
          'Akun perawat wajib terhubung ke kamar/bangsal yang valid.',
        );
      }
    }

    final prefix = switch (role) {
      UserRole.nurse => 'user-nurse',
      UserRole.admin => 'user-admin',
      UserRole.driver => 'user-driver',
    };
    final created = AppUser(
      id: '$prefix-${DateTime.now().microsecondsSinceEpoch}',
      username: trimmedUsername,
      fullName: trimmedName,
      role: role,
      wardId: role == UserRole.nurse ? wardId : null,
      isAvailable: role == UserRole.driver ? isAvailable : true,
      isActive: isActive,
      todayTripCount: 0,
    );

    final payload = {
      ...created.toJson(),
      'password': password,
    };

    final inserted = await dataSource.client
        .from('users')
        .insert(payload)
        .select(SupabaseDataSource.userPublicColumns)
        .single();

    final persisted = AppUser.fromJson(Map<String, dynamic>.from(inserted));
    dataSource.upsertUser(persisted);
    return persisted;
  }

  @override
  Future<AppUser> updateUser({
    required String id,
    required String fullName,
    required UserRole role,
    String? wardId,
    required bool isAvailable,
    required bool isActive,
    String? newPassword,
  }) async {
    final existingRow = await dataSource.client
        .from('users')
        .select('id')
        .eq('id', id)
        .maybeSingle();
    if (existingRow == null) {
      throw StateError('Akun pengguna tidak ditemukan.');
    }

    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi.');
    }
    if (role == UserRole.nurse) {
      if (wardId == null || !await _wardExists(wardId)) {
        throw ArgumentError(
          'Akun perawat wajib terhubung ke kamar/bangsal yang valid.',
        );
      }
    }
    if (newPassword != null &&
        newPassword.isNotEmpty &&
        newPassword.length < 6) {
      throw ArgumentError('Kata sandi baru minimal 6 karakter.');
    }

    final updates = <String, dynamic>{
      'full_name': trimmedName,
      'role': role.apiValue,
      'ward_id': role == UserRole.nurse ? wardId : null,
      'is_available': role == UserRole.driver ? isAvailable : true,
      'is_active': isActive,
    };
    if (newPassword != null && newPassword.isNotEmpty) {
      updates['password'] = newPassword;
    }

    final updatedRow = await dataSource.client
        .from('users')
        .update(updates)
        .eq('id', id)
        .select(SupabaseDataSource.userPublicColumns)
        .single();

    final updated = AppUser.fromJson(Map<String, dynamic>.from(updatedRow));
    dataSource.upsertUser(updated);
    return updated;
  }

  @override
  Future<void> deleteUser({
    required String id,
    required String currentAdminId,
  }) async {
    if (id == currentAdminId) {
      throw StateError('Anda tidak dapat menghapus akun yang sedang digunakan.');
    }

    final existingRow = await dataSource.client
        .from('users')
        .select('id')
        .eq('id', id)
        .maybeSingle();
    if (existingRow == null) {
      throw StateError('Akun pengguna tidak ditemukan.');
    }

    final activeRequests = await dataSource.client
        .from('ambulance_requests')
        .select('id')
        .not('status', 'in', '(${_terminalStatuses.join(',')})')
        .or('nurse_id.eq.$id,driver_id.eq.$id,admin_id.eq.$id');
    if ((activeRequests as List<dynamic>).isNotEmpty) {
      throw StateError(
        'Akun masih terkait dengan operasi ambulans yang sedang berjalan.',
      );
    }

    await dataSource.client.from('users').delete().eq('id', id);
    dataSource.removeUser(id);
  }

  @override
  Future<List<Ward>> getWards() async {
    final rows = await dataSource.client
        .from('wards')
        .select()
        .order('name', ascending: true);
    final items = (rows as List<dynamic>)
        .map((row) => Ward.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);

    dataSource.cacheWards(items);
    return items;
  }

  @override
  Future<Ward> createWard({
    required String name,
    required String floor,
    required String building,
  }) async {
    final trimmedName = name.trim();
    final trimmedFloor = floor.trim();
    final trimmedBuilding = building.trim();

    if (trimmedName.isEmpty ||
        trimmedFloor.isEmpty ||
        trimmedBuilding.isEmpty) {
      throw ArgumentError('Nama bangsal, lantai, dan gedung wajib diisi.');
    }

    final created = Ward(
      id: 'ward-${DateTime.now().microsecondsSinceEpoch}',
      name: trimmedName,
      floor: trimmedFloor,
      building: trimmedBuilding,
    );

    final inserted = await dataSource.client
        .from('wards')
        .insert(created.toJson())
        .select()
        .single();

    final persisted = Ward.fromJson(Map<String, dynamic>.from(inserted));
    dataSource.upsertWard(persisted);
    return persisted;
  }

  @override
  Future<Ward> updateWard({
    required String id,
    required String name,
    required String floor,
    required String building,
  }) async {
    if (!await _wardExists(id)) {
      throw StateError('Kamar/Bangsal tidak ditemukan.');
    }

    final trimmedName = name.trim();
    final trimmedFloor = floor.trim();
    final trimmedBuilding = building.trim();
    if (trimmedName.isEmpty ||
        trimmedFloor.isEmpty ||
        trimmedBuilding.isEmpty) {
      throw ArgumentError('Nama bangsal, lantai, dan gedung wajib diisi.');
    }

    final updatedRow = await dataSource.client
        .from('wards')
        .update({
          'name': trimmedName,
          'floor': trimmedFloor,
          'building': trimmedBuilding,
        })
        .eq('id', id)
        .select()
        .single();

    final updated = Ward.fromJson(Map<String, dynamic>.from(updatedRow));
    dataSource.upsertWard(updated);
    return updated;
  }

  @override
  Future<void> deleteWard(String id) async {
    if (!await _wardExists(id)) {
      throw StateError('Kamar/Bangsal tidak ditemukan.');
    }

    final activeNurses = await dataSource.client
        .from('users')
        .select('id')
        .eq('ward_id', id)
        .eq('is_active', true);
    if ((activeNurses as List<dynamic>).isNotEmpty) {
      throw StateError(
        'Kamar/Bangsal masih terhubung dengan akun perawat aktif.',
      );
    }

    final activeRequests = await dataSource.client
        .from('ambulance_requests')
        .select('id')
        .eq('ward_id', id)
        .not('status', 'in', '(${_terminalStatuses.join(',')})');
    if ((activeRequests as List<dynamic>).isNotEmpty) {
      throw StateError(
        'Kamar/Bangsal masih memiliki permintaan ambulans yang sedang berjalan.',
      );
    }

    await dataSource.client.from('wards').delete().eq('id', id);
    dataSource.removeWard(id);
  }

  @override
  Future<List<AmbulanceUnit>> getUnits({AmbulanceUnitStatus? status}) async {
    var query = dataSource.client.from('ambulance_units').select();
    if (status != null) {
      query = query.eq('status', status.apiValue);
    }
    final rows = await query.order('plate_number', ascending: true);
    final items = (rows as List<dynamic>)
        .map(
          (row) =>
              AmbulanceUnit.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);

    if (status == null) {
      dataSource.cacheUnits(items);
    }
    return items;
  }

  @override
  Future<AmbulanceUnit> createUnit({
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    AmbulanceUnitStatus status = AmbulanceUnitStatus.available,
  }) async {
    final normalizedPlate = plateNumber.trim().toUpperCase();
    if (normalizedPlate.isEmpty) {
      throw ArgumentError('Nomor polisi unit wajib diisi.');
    }

    final duplicate = await dataSource.client
        .from('ambulance_units')
        .select('id')
        .ilike('plate_number', normalizedPlate)
        .maybeSingle();
    if (duplicate != null) {
      throw StateError('Nomor polisi "$normalizedPlate" sudah terdaftar.');
    }

    final created = AmbulanceUnit(
      id: 'unit-${DateTime.now().microsecondsSinceEpoch}',
      plateNumber: normalizedPlate,
      vehicleType: vehicleType,
      status: status,
    );

    final inserted = await dataSource.client
        .from('ambulance_units')
        .insert(created.toJson())
        .select()
        .single();

    final persisted = AmbulanceUnit.fromJson(Map<String, dynamic>.from(inserted));
    dataSource.upsertUnit(persisted);
    return persisted;
  }

  @override
  Future<AmbulanceUnit> updateUnit({
    required String id,
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    required AmbulanceUnitStatus status,
  }) async {
    final existingRow = await dataSource.client
        .from('ambulance_units')
        .select('id')
        .eq('id', id)
        .maybeSingle();
    if (existingRow == null) {
      throw StateError('Unit ambulans tidak ditemukan.');
    }

    final normalizedPlate = plateNumber.trim().toUpperCase();
    if (normalizedPlate.isEmpty) {
      throw ArgumentError('Nomor polisi unit wajib diisi.');
    }

    final duplicate = await dataSource.client
        .from('ambulance_units')
        .select('id')
        .neq('id', id)
        .ilike('plate_number', normalizedPlate)
        .maybeSingle();
    if (duplicate != null) {
      throw StateError('Nomor polisi "$normalizedPlate" sudah terdaftar.');
    }

    final updatedRow = await dataSource.client
        .from('ambulance_units')
        .update({
          'plate_number': normalizedPlate,
          'vehicle_type': vehicleType.apiValue,
          'status': status.apiValue,
        })
        .eq('id', id)
        .select()
        .single();

    final updated = AmbulanceUnit.fromJson(Map<String, dynamic>.from(updatedRow));
    dataSource.upsertUnit(updated);
    return updated;
  }

  @override
  Future<void> deleteUnit(String id) async {
    final existingRow = await dataSource.client
        .from('ambulance_units')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (existingRow == null) {
      throw StateError('Unit ambulans tidak ditemukan.');
    }

    final unit = AmbulanceUnit.fromJson(Map<String, dynamic>.from(existingRow));
    if (unit.status == AmbulanceUnitStatus.inUse) {
      throw StateError(
        'Unit ${unit.plateNumber} sedang bertugas dan tidak dapat dihapus.',
      );
    }

    final activeRequests = await dataSource.client
        .from('ambulance_requests')
        .select('id')
        .eq('unit_id', id)
        .not('status', 'in', '(${_terminalStatuses.join(',')})');
    if ((activeRequests as List<dynamic>).isNotEmpty) {
      throw StateError(
        'Unit masih terhubung dengan operasi ambulans yang sedang berjalan.',
      );
    }

    await dataSource.client.from('ambulance_units').delete().eq('id', id);
    dataSource.removeUnit(id);
  }

  Future<bool> _wardExists(String wardId) async {
    final row = await dataSource.client
        .from('wards')
        .select('id')
        .eq('id', wardId)
        .maybeSingle();
    return row != null;
  }
}

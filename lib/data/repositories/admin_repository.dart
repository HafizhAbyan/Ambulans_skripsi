import '../../core/constants/app_enums.dart';
import '../datasources/mock_data_source.dart';
import '../models/ambulance_unit.dart';
import '../models/app_user.dart';
import '../models/ward.dart';

/// Contract for Admin Master Data CRUD operations (Users, Wards, Ambulance Units).
/// Designed so MockAdminRepository can be swapped with RemoteAdminRepository
/// when the RSUD REST API is ready.
abstract class AdminRepository {
  Future<List<AppUser>> getUsers({UserRole? role});

  Future<AppUser> createUser({
    required String username,
    required String password,
    required String fullName,
    required UserRole role,
    String? wardId,
    bool isAvailable = true,
    bool isActive = true,
  });

  Future<AppUser> updateUser({
    required String id,
    required String fullName,
    required UserRole role,
    String? wardId,
    required bool isAvailable,
    required bool isActive,
    String? newPassword,
  });

  Future<void> deleteUser({
    required String id,
    required String currentAdminId,
  });

  Future<List<Ward>> getWards();

  Future<Ward> createWard({
    required String name,
    required String floor,
    required String building,
  });

  Future<Ward> updateWard({
    required String id,
    required String name,
    required String floor,
    required String building,
  });

  Future<void> deleteWard(String id);

  Future<List<AmbulanceUnit>> getUnits({AmbulanceUnitStatus? status});

  Future<AmbulanceUnit> createUnit({
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    AmbulanceUnitStatus status = AmbulanceUnitStatus.available,
  });

  Future<AmbulanceUnit> updateUnit({
    required String id,
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    required AmbulanceUnitStatus status,
  });

  Future<void> deleteUnit(String id);
}

class MockAdminRepository implements AdminRepository {
  MockAdminRepository({required this.dataSource});

  final MockDataSource dataSource;

  @override
  Future<List<AppUser>> getUsers({UserRole? role}) async {
    final items = dataSource.users.where((user) {
      if (role != null && user.role != role) return false;
      return true;
    }).toList()
      ..sort((a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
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
    if (dataSource.usernameExists(trimmedUsername)) {
      throw StateError('Username "$trimmedUsername" sudah digunakan.');
    }
    if (password.length < 6) {
      throw ArgumentError('Kata sandi minimal 6 karakter.');
    }
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi.');
    }
    if (role == UserRole.nurse && (wardId == null || dataSource.findWardById(wardId) == null)) {
      throw ArgumentError('Akun perawat wajib terhubung ke kamar/bangsal yang valid.');
    }

    var nextNumber = dataSource.users.length + 1;
    final prefix = switch (role) {
      UserRole.nurse => 'user-nurse',
      UserRole.admin => 'user-admin',
      UserRole.driver => 'user-driver',
    };
    while (dataSource.users.any((u) => u.id == '$prefix-$nextNumber')) {
      nextNumber++;
    }

    final created = AppUser(
      id: '$prefix-$nextNumber',
      username: trimmedUsername,
      fullName: trimmedName,
      role: role,
      wardId: role == UserRole.nurse ? wardId : null,
      isAvailable: role == UserRole.driver ? isAvailable : true,
      isActive: isActive,
      todayTripCount: 0,
    );

    dataSource.users.add(created);
    dataSource.setPassword(trimmedUsername, password);
    return created;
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
    final index = dataSource.users.indexWhere((u) => u.id == id);
    if (index == -1) {
      throw StateError('Akun pengguna tidak ditemukan.');
    }

    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi.');
    }
    if (role == UserRole.nurse && (wardId == null || dataSource.findWardById(wardId) == null)) {
      throw ArgumentError('Akun perawat wajib terhubung ke kamar/bangsal yang valid.');
    }
    if (newPassword != null && newPassword.isNotEmpty && newPassword.length < 6) {
      throw ArgumentError('Kata sandi baru minimal 6 karakter.');
    }

    final existing = dataSource.users[index];
    final updated = existing.copyWith(
      fullName: trimmedName,
      role: role,
      wardId: role == UserRole.nurse ? wardId : null,
      clearWardId: role != UserRole.nurse,
      isAvailable: role == UserRole.driver ? isAvailable : true,
      isActive: isActive,
    );

    dataSource.users[index] = updated;
    if (newPassword != null && newPassword.isNotEmpty) {
      dataSource.setPassword(existing.username, newPassword);
    }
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

    final index = dataSource.users.indexWhere((u) => u.id == id);
    if (index == -1) {
      throw StateError('Akun pengguna tidak ditemukan.');
    }

    final hasActiveRequest = dataSource.requests.any(
      (r) =>
          !r.status.isTerminal &&
          (r.nurseId == id || r.driverId == id || r.adminId == id),
    );
    if (hasActiveRequest) {
      throw StateError(
        'Akun masih terkait dengan operasi ambulans yang sedang berjalan.',
      );
    }

    final removed = dataSource.users.removeAt(index);
    dataSource.removePassword(removed.username);
  }

  @override
  Future<List<Ward>> getWards() async {
    final items = List<Ward>.from(dataSource.wards)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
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

    if (trimmedName.isEmpty || trimmedFloor.isEmpty || trimmedBuilding.isEmpty) {
      throw ArgumentError('Nama bangsal, lantai, dan gedung wajib diisi.');
    }

    var nextNumber = dataSource.wards.length + 1;
    while (dataSource.wards.any((w) => w.id == 'ward-$nextNumber')) {
      nextNumber++;
    }

    final created = Ward(
      id: 'ward-$nextNumber',
      name: trimmedName,
      floor: trimmedFloor,
      building: trimmedBuilding,
    );
    dataSource.wards.add(created);
    return created;
  }

  @override
  Future<Ward> updateWard({
    required String id,
    required String name,
    required String floor,
    required String building,
  }) async {
    final index = dataSource.wards.indexWhere((w) => w.id == id);
    if (index == -1) {
      throw StateError('Kamar/Bangsal tidak ditemukan.');
    }

    final trimmedName = name.trim();
    final trimmedFloor = floor.trim();
    final trimmedBuilding = building.trim();
    if (trimmedName.isEmpty || trimmedFloor.isEmpty || trimmedBuilding.isEmpty) {
      throw ArgumentError('Nama bangsal, lantai, dan gedung wajib diisi.');
    }

    final updated = dataSource.wards[index].copyWith(
      name: trimmedName,
      floor: trimmedFloor,
      building: trimmedBuilding,
    );
    dataSource.wards[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteWard(String id) async {
    final index = dataSource.wards.indexWhere((w) => w.id == id);
    if (index == -1) {
      throw StateError('Kamar/Bangsal tidak ditemukan.');
    }

    final hasNurse = dataSource.users.any((u) => u.wardId == id && u.isActive);
    if (hasNurse) {
      throw StateError(
        'Kamar/Bangsal masih terhubung dengan akun perawat aktif.',
      );
    }

    final hasActiveRequest = dataSource.requests.any(
      (r) => !r.status.isTerminal && r.wardId == id,
    );
    if (hasActiveRequest) {
      throw StateError(
        'Kamar/Bangsal masih memiliki permintaan ambulans yang sedang berjalan.',
      );
    }

    dataSource.wards.removeAt(index);
  }

  @override
  Future<List<AmbulanceUnit>> getUnits({AmbulanceUnitStatus? status}) async {
    final items = dataSource.units.where((unit) {
      if (status != null && unit.status != status) return false;
      return true;
    }).toList()
      ..sort((a, b) => a.plateNumber.toLowerCase().compareTo(b.plateNumber.toLowerCase()));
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

    final duplicate = dataSource.units.any(
      (u) => u.plateNumber.trim().toUpperCase() == normalizedPlate,
    );
    if (duplicate) {
      throw StateError('Nomor polisi "$normalizedPlate" sudah terdaftar.');
    }

    var nextNumber = dataSource.units.length + 1;
    while (dataSource.units.any((u) => u.id == 'unit-$nextNumber')) {
      nextNumber++;
    }

    final created = AmbulanceUnit(
      id: 'unit-$nextNumber',
      plateNumber: normalizedPlate,
      vehicleType: vehicleType,
      status: status,
    );
    dataSource.units.add(created);
    return created;
  }

  @override
  Future<AmbulanceUnit> updateUnit({
    required String id,
    required String plateNumber,
    required AmbulanceVehicleType vehicleType,
    required AmbulanceUnitStatus status,
  }) async {
    final index = dataSource.units.indexWhere((u) => u.id == id);
    if (index == -1) {
      throw StateError('Unit ambulans tidak ditemukan.');
    }

    final normalizedPlate = plateNumber.trim().toUpperCase();
    if (normalizedPlate.isEmpty) {
      throw ArgumentError('Nomor polisi unit wajib diisi.');
    }

    final duplicate = dataSource.units.any(
      (u) => u.id != id && u.plateNumber.trim().toUpperCase() == normalizedPlate,
    );
    if (duplicate) {
      throw StateError('Nomor polisi "$normalizedPlate" sudah terdaftar.');
    }

    final updated = dataSource.units[index].copyWith(
      plateNumber: normalizedPlate,
      vehicleType: vehicleType,
      status: status,
    );
    dataSource.units[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteUnit(String id) async {
    final index = dataSource.units.indexWhere((u) => u.id == id);
    if (index == -1) {
      throw StateError('Unit ambulans tidak ditemukan.');
    }

    final unit = dataSource.units[index];
    if (unit.status == AmbulanceUnitStatus.inUse) {
      throw StateError(
        'Unit ${unit.plateNumber} sedang bertugas dan tidak dapat dihapus.',
      );
    }

    final hasActiveRequest = dataSource.requests.any(
      (r) => !r.status.isTerminal && r.unitId == id,
    );
    if (hasActiveRequest) {
      throw StateError(
        'Unit masih terhubung dengan operasi ambulans yang sedang berjalan.',
      );
    }

    dataSource.units.removeAt(index);
  }
}

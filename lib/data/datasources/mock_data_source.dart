import '../../core/constants/app_enums.dart';
import '../models/ai_dispatch_recommendation.dart';
import '../models/ambulance_request.dart';
import '../models/ambulance_unit.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/ward.dart';

/// In-memory mock data source mirroring the planned RSUD REST API contract.
/// Replace or pair with a RemoteDataSource once hospital endpoints are available.
class MockDataSource {
  MockDataSource() {
    _seedInitialData();
  }

  final List<Ward> wards = [];
  final List<AppUser> users = [];
  final Map<String, String> _passwords = {};
  final List<AmbulanceUnit> units = [];
  final List<AmbulanceRequest> requests = [];
  final List<ChatMessage> messages = [];

  void _seedInitialData() {
    wards.addAll(const [
      Ward(id: 'ward-1', name: 'Bangsal Melati', floor: 'Lt. 2', building: 'Gedung A'),
      Ward(id: 'ward-2', name: 'Bangsal Mawar', floor: 'Lt. 3', building: 'Gedung A'),
      Ward(id: 'ward-3', name: 'Ruang VIP Anggrek', floor: 'Lt. 4', building: 'Gedung Utama'),
    ]);

    users.addAll(const [
      AppUser(
        id: 'user-nurse-1',
        username: 'perawat_melati',
        fullName: 'Ns. Siti Rahmawati (Bangsal Melati)',
        role: UserRole.nurse,
        wardId: 'ward-1',
      ),
      AppUser(
        id: 'user-admin-1',
        username: 'admin_rsud',
        fullName: 'Bapak Hendra (Admin Dispatcher)',
        role: UserRole.admin,
      ),
      AppUser(
        id: 'user-driver-1',
        username: 'supir_budi',
        fullName: 'Budi Santoso',
        role: UserRole.driver,
        isAvailable: true,
        todayTripCount: 1,
      ),
      AppUser(
        id: 'user-driver-2',
        username: 'supir_agus',
        fullName: 'Agus Setiawan',
        role: UserRole.driver,
        isAvailable: true,
        todayTripCount: 3,
      ),
    ]);

    _passwords.addAll(const {
      'perawat_melati': '123456',
      'admin_rsud': '123456',
      'supir_budi': '123456',
      'supir_agus': '123456',
    });

    units.addAll(const [
      AmbulanceUnit(
        id: 'unit-1',
        plateNumber: 'B 1901 RSU',
        vehicleType: AmbulanceVehicleType.transport,
        status: AmbulanceUnitStatus.available,
      ),
      AmbulanceUnit(
        id: 'unit-2',
        plateNumber: 'B 1902 RSU',
        vehicleType: AmbulanceVehicleType.hearse,
        status: AmbulanceUnitStatus.available,
      ),
      AmbulanceUnit(
        id: 'unit-3',
        plateNumber: 'B 1903 RSU',
        vehicleType: AmbulanceVehicleType.vipReferral,
        status: AmbulanceUnitStatus.available,
      ),
      AmbulanceUnit(
        id: 'unit-4',
        plateNumber: 'B 1904 RSU',
        vehicleType: AmbulanceVehicleType.vipReferral,
        status: AmbulanceUnitStatus.inUse,
      ),
    ]);

    final now = DateTime.now();

    requests.addAll([
      AmbulanceRequest(
        id: 'req-1',
        requestCode: 'AMB-2026-001',
        wardId: 'ward-1',
        nurseId: 'user-nurse-1',
        serviceCategory: ServiceCategory.discharge,
        patientRefCode: 'RM-2026-0412',
        destinationAddress: 'Jl. Merdeka No. 45, Kec. Sukamaju',
        mapsReferUrl: 'https://maps.google.com/?q=Jl.+Merdeka+No.+45',
        notes: 'Pasien pemulangan rawat inap, membutuhkan bantuan brankar.',
        aiRecommendation: const AiDispatchRecommendation(
          priorityLevel: AiPriorityLevel.medium,
          recommendedVehicleType: AmbulanceVehicleType.transport,
          recommendedDriverId: 'user-driver-1',
          recommendedUnitId: 'unit-1',
          reason:
              'Kategori "Pemulangan Rawat Inap" dipetakan ke Prioritas Sedang dengan unit Ambulans Transport. Supir Budi Santoso direkomendasikan karena status siap dengan beban terendah hari ini (1 trip).',
        ),
        status: RequestStatus.pending,
        createdAt: now.subtract(const Duration(minutes: 20)),
      ),
      AmbulanceRequest(
        id: 'req-2',
        requestCode: 'AMB-2026-002',
        wardId: 'ward-1',
        nurseId: 'user-nurse-1',
        adminId: 'user-admin-1',
        driverId: 'user-driver-1',
        unitId: 'unit-4',
        serviceCategory: ServiceCategory.vipReferral,
        patientRefCode: 'RM-2026-0398',
        destinationAddress: 'RSUPN Dr. Cipto Mangunkusumo, Jakarta Pusat',
        mapsReferUrl:
            'https://maps.google.com/?q=RSUPN+Dr.+Cipto+Mangunkusumo',
        notes: 'Rujukan VIP membutuhkan oksigen portabel dan brankar.',
        aiRecommendation: const AiDispatchRecommendation(
          priorityLevel: AiPriorityLevel.high,
          recommendedVehicleType: AmbulanceVehicleType.vipReferral,
          recommendedDriverId: 'user-driver-1',
          recommendedUnitId: 'unit-4',
          reason:
              'Kategori "Rujukan RS Pusat / VIP" dipetakan ke Prioritas Tinggi dengan unit Ambulans Rujukan / VIP.',
        ),
        status: RequestStatus.onPickup,
        createdAt: now.subtract(const Duration(minutes: 45)),
        assignedAt: now.subtract(const Duration(minutes: 30)),
      ),
      AmbulanceRequest(
        id: 'req-3',
        requestCode: 'AMB-2026-003',
        wardId: 'ward-1',
        nurseId: 'user-nurse-1',
        adminId: 'user-admin-1',
        driverId: 'user-driver-2',
        unitId: 'unit-2',
        serviceCategory: ServiceCategory.deceased,
        patientRefCode: 'RM-2026-0381',
        destinationAddress: 'Jl. Kenanga No. 12, Kel. Harapan Jaya',
        notes: 'Pemulangan jenazah didampingi pihak keluarga.',
        completionNotes:
            'Jenazah telah diterima pihak keluarga di alamat tujuan dengan baik.',
        status: RequestStatus.completed,
        createdAt: now.subtract(const Duration(hours: 5)),
        assignedAt: now.subtract(const Duration(hours: 4, minutes: 45)),
        completedAt: now.subtract(const Duration(hours: 3, minutes: 10)),
      ),
      AmbulanceRequest(
        id: 'req-4',
        requestCode: 'AMB-2026-004',
        wardId: 'ward-1',
        nurseId: 'user-nurse-1',
        adminId: 'user-admin-1',
        serviceCategory: ServiceCategory.special,
        patientRefCode: 'RM-2026-0375',
        destinationAddress:
            'Klinik Hemodialisa Harapan, Jl. Sudirman No. 88',
        notes: 'Pengantaran pasien kontrol rutin.',
        rejectionReason:
            'Seluruh unit ambulans sedang dalam penugasan rujukan darurat; mohon ajukan ulang pada sesi berikutnya.',
        status: RequestStatus.rejected,
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
    ]);

    messages.addAll([
      ChatMessage(
        id: 'msg-1',
        requestId: 'req-2',
        senderId: 'user-driver-1',
        senderName: 'Budi Santoso',
        messageText:
            'Selamat siang Ns. Siti, saya sudah menuju lobi Gedung A untuk penjemputan pasien RM-2026-0398.',
        sentAt: now.subtract(const Duration(minutes: 25)),
      ),
      ChatMessage(
        id: 'msg-2',
        requestId: 'req-2',
        senderId: 'user-nurse-1',
        senderName: 'Ns. Siti Rahmawati (Bangsal Melati)',
        messageText:
            'Baik Pak Budi, pasien sudah siap di ruang tunggu Bangsal Melati Lt. 2 dengan oksigen portabel.',
        sentAt: now.subtract(const Duration(minutes: 22)),
      ),
      ChatMessage(
        id: 'msg-3',
        requestId: 'req-3',
        senderId: 'user-driver-2',
        senderName: 'Agus Setiawan',
        messageText:
            'Unit jenazah B 1902 RSU sudah tiba di alamat tujuan bersama keluarga.',
        sentAt: now.subtract(const Duration(hours: 3, minutes: 20)),
      ),
      ChatMessage(
        id: 'msg-4',
        requestId: 'req-3',
        senderId: 'user-nurse-1',
        senderName: 'Ns. Siti Rahmawati (Bangsal Melati)',
        messageText:
            'Terima kasih banyak Pak Agus atas bantuannya.',
        sentAt: now.subtract(const Duration(hours: 3, minutes: 15)),
      ),
    ]);
  }

  AppUser? authenticate(String username, String password) {
    final expected = _passwords[username.trim()];
    if (expected == null || expected != password) {
      return null;
    }
    for (final user in users) {
      if (user.username == username.trim() && user.isActive) {
        return user;
      }
    }
    return null;
  }

  bool changePassword({
    required String username,
    required String currentPassword,
    required String newPassword,
  }) {
    final trimmed = username.trim();
    final expected = _passwords[trimmed];
    if (expected == null || expected != currentPassword || newPassword.length < 6) {
      return false;
    }
    _passwords[trimmed] = newPassword;
    return true;
  }

  void setPassword(String username, String password) {
    _passwords[username.trim()] = password;
  }

  void removePassword(String username) {
    _passwords.remove(username.trim());
  }

  void renameUsernamePassword(String oldUsername, String newUsername) {
    final oldTrimmed = oldUsername.trim();
    final newTrimmed = newUsername.trim();
    if (oldTrimmed == newTrimmed) return;
    final existingPassword = _passwords.remove(oldTrimmed);
    if (existingPassword != null) {
      _passwords[newTrimmed] = existingPassword;
    }
  }

  bool usernameExists(String username, {String? excludeUserId}) {
    final normalized = username.trim().toLowerCase();
    return users.any(
      (user) =>
          user.id != excludeUserId &&
          user.username.trim().toLowerCase() == normalized,
    );
  }

  Ward? findWardById(String? wardId) {
    if (wardId == null) return null;
    for (final ward in wards) {
      if (ward.id == wardId) return ward;
    }
    return null;
  }

  AppUser? findUserById(String? userId) {
    if (userId == null) return null;
    for (final user in users) {
      if (user.id == userId) return user;
    }
    return null;
  }

  AmbulanceUnit? findUnitById(String? unitId) {
    if (unitId == null) return null;
    for (final unit in units) {
      if (unit.id == unitId) return unit;
    }
    return null;
  }
}

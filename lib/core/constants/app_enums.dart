enum UserRole {
  nurse,
  admin,
  driver;

  String get label => switch (this) {
        UserRole.nurse => 'Perawat (Kamar)',
        UserRole.admin => 'Admin Dispatcher',
        UserRole.driver => 'Supir Ambulans',
      };
}

enum ServiceCategory {
  discharge,
  deceased,
  vipReferral,
  special;

  String get label => switch (this) {
        ServiceCategory.discharge => 'Pemulangan Rawat Inap',
        ServiceCategory.deceased => 'Pemulangan Jenazah',
        ServiceCategory.vipReferral => 'Rujukan RS Pusat / VIP',
        ServiceCategory.special => 'Kondisi Khusus',
      };
}

enum AmbulanceVehicleType {
  transport,
  hearse,
  vipReferral;

  String get label => switch (this) {
        AmbulanceVehicleType.transport => 'Ambulans Transport',
        AmbulanceVehicleType.hearse => 'Ambulans Jenazah',
        AmbulanceVehicleType.vipReferral => 'Ambulans Rujukan / VIP',
      };
}

enum AmbulanceUnitStatus {
  available,
  inUse,
  maintenance;

  String get label => switch (this) {
        AmbulanceUnitStatus.available => 'Tersedia',
        AmbulanceUnitStatus.inUse => 'Sedang Bertugas',
        AmbulanceUnitStatus.maintenance => 'Perawatan',
      };
}

enum RequestStatus {
  pending,
  assigned,
  onPickup,
  inTransit,
  completed,
  rejected,
  cancelled;

  String get label => switch (this) {
        RequestStatus.pending => 'Menunggu Verifikasi',
        RequestStatus.assigned => 'Supir Ditugaskan',
        RequestStatus.onPickup => 'Menuju Penjemputan',
        RequestStatus.inTransit => 'Dalam Perjalanan',
        RequestStatus.completed => 'Selesai',
        RequestStatus.rejected => 'Ditolak',
        RequestStatus.cancelled => 'Dibatalkan',
      };

  bool get isChatOpen =>
      this == RequestStatus.assigned ||
      this == RequestStatus.onPickup ||
      this == RequestStatus.inTransit;

  bool get isTerminal =>
      this == RequestStatus.completed ||
      this == RequestStatus.rejected ||
      this == RequestStatus.cancelled;

  RequestStatus? get nextDriverStatus => switch (this) {
        RequestStatus.assigned => RequestStatus.onPickup,
        RequestStatus.onPickup => RequestStatus.inTransit,
        RequestStatus.inTransit => RequestStatus.completed,
        _ => null,
      };
}

enum AiPriorityLevel {
  high,
  medium,
  normal;

  String get label => switch (this) {
        AiPriorityLevel.high => 'Prioritas Tinggi',
        AiPriorityLevel.medium => 'Prioritas Sedang',
        AiPriorityLevel.normal => 'Reguler',
      };
}

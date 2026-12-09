enum UserRole {
  nurse,
  admin,
  driver;

  String get label => switch (this) {
        UserRole.nurse => 'Perawat (Kamar)',
        UserRole.admin => 'Admin Dispatcher',
        UserRole.driver => 'Supir Ambulans',
      };

  String get apiValue => switch (this) {
        UserRole.nurse => 'NURSE',
        UserRole.admin => 'ADMIN',
        UserRole.driver => 'DRIVER',
      };

  static UserRole fromApiValue(String value) {
    return switch (value.trim().toUpperCase()) {
      'NURSE' => UserRole.nurse,
      'ADMIN' => UserRole.admin,
      'DRIVER' => UserRole.driver,
      _ => throw ArgumentError('Nilai UserRole tidak dikenal: $value'),
    };
  }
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

  String get apiValue => switch (this) {
        ServiceCategory.discharge => 'DISCHARGE',
        ServiceCategory.deceased => 'DECEASED',
        ServiceCategory.vipReferral => 'VIP_REFERRAL',
        ServiceCategory.special => 'SPECIAL',
      };

  static ServiceCategory fromApiValue(String value) {
    return switch (value.trim().toUpperCase()) {
      'DISCHARGE' => ServiceCategory.discharge,
      'DECEASED' => ServiceCategory.deceased,
      'VIP_REFERRAL' => ServiceCategory.vipReferral,
      'SPECIAL' => ServiceCategory.special,
      _ => throw ArgumentError('Nilai ServiceCategory tidak dikenal: $value'),
    };
  }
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

  String get apiValue => switch (this) {
        AmbulanceVehicleType.transport => 'TRANSPORT',
        AmbulanceVehicleType.hearse => 'HEARSE',
        AmbulanceVehicleType.vipReferral => 'VIP_REFERRAL',
      };

  static AmbulanceVehicleType fromApiValue(String value) {
    return switch (value.trim().toUpperCase()) {
      'TRANSPORT' => AmbulanceVehicleType.transport,
      'HEARSE' => AmbulanceVehicleType.hearse,
      'VIP_REFERRAL' => AmbulanceVehicleType.vipReferral,
      _ => throw ArgumentError(
          'Nilai AmbulanceVehicleType tidak dikenal: $value',
        ),
    };
  }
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

  String get apiValue => switch (this) {
        AmbulanceUnitStatus.available => 'AVAILABLE',
        AmbulanceUnitStatus.inUse => 'IN_USE',
        AmbulanceUnitStatus.maintenance => 'MAINTENANCE',
      };

  static AmbulanceUnitStatus fromApiValue(String value) {
    return switch (value.trim().toUpperCase()) {
      'AVAILABLE' => AmbulanceUnitStatus.available,
      'IN_USE' => AmbulanceUnitStatus.inUse,
      'MAINTENANCE' => AmbulanceUnitStatus.maintenance,
      _ => throw ArgumentError(
          'Nilai AmbulanceUnitStatus tidak dikenal: $value',
        ),
    };
  }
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

  String get apiValue => switch (this) {
        RequestStatus.pending => 'PENDING',
        RequestStatus.assigned => 'ASSIGNED',
        RequestStatus.onPickup => 'ON_PICKUP',
        RequestStatus.inTransit => 'IN_TRANSIT',
        RequestStatus.completed => 'COMPLETED',
        RequestStatus.rejected => 'REJECTED',
        RequestStatus.cancelled => 'CANCELLED',
      };

  static RequestStatus fromApiValue(String value) {
    return switch (value.trim().toUpperCase()) {
      'PENDING' => RequestStatus.pending,
      'ASSIGNED' => RequestStatus.assigned,
      'ON_PICKUP' => RequestStatus.onPickup,
      'IN_TRANSIT' => RequestStatus.inTransit,
      'COMPLETED' => RequestStatus.completed,
      'REJECTED' => RequestStatus.rejected,
      'CANCELLED' => RequestStatus.cancelled,
      _ => throw ArgumentError('Nilai RequestStatus tidak dikenal: $value'),
    };
  }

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

  String get apiValue => switch (this) {
        AiPriorityLevel.high => 'HIGH',
        AiPriorityLevel.medium => 'MEDIUM',
        AiPriorityLevel.normal => 'NORMAL',
      };

  static AiPriorityLevel fromApiValue(String value) {
    return switch (value.trim().toUpperCase()) {
      'HIGH' => AiPriorityLevel.high,
      'MEDIUM' => AiPriorityLevel.medium,
      'NORMAL' => AiPriorityLevel.normal,
      _ => throw ArgumentError('Nilai AiPriorityLevel tidak dikenal: $value'),
    };
  }
}

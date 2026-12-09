import '../../core/constants/app_enums.dart';

class AmbulanceUnit {
  const AmbulanceUnit({
    required this.id,
    required this.plateNumber,
    required this.vehicleType,
    required this.status,
  });

  final String id;
  final String plateNumber;
  final AmbulanceVehicleType vehicleType;
  final AmbulanceUnitStatus status;

  factory AmbulanceUnit.fromJson(Map<String, dynamic> json) {
    return AmbulanceUnit(
      id: json['id'] as String,
      plateNumber: json['plate_number'] as String,
      vehicleType:
          AmbulanceVehicleType.fromApiValue(json['vehicle_type'] as String),
      status: AmbulanceUnitStatus.fromApiValue(json['status'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'plate_number': plateNumber,
      'vehicle_type': vehicleType.apiValue,
      'status': status.apiValue,
    };
  }

  AmbulanceUnit copyWith({
    String? plateNumber,
    AmbulanceVehicleType? vehicleType,
    AmbulanceUnitStatus? status,
  }) {
    return AmbulanceUnit(
      id: id,
      plateNumber: plateNumber ?? this.plateNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      status: status ?? this.status,
    );
  }
}

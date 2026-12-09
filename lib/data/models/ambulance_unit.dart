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

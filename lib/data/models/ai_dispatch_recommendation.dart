import '../../core/constants/app_enums.dart';

class AiDispatchRecommendation {
  const AiDispatchRecommendation({
    required this.priorityLevel,
    required this.recommendedVehicleType,
    required this.reason,
    this.recommendedDriverId,
    this.recommendedUnitId,
  });

  final AiPriorityLevel priorityLevel;
  final AmbulanceVehicleType recommendedVehicleType;
  final String? recommendedDriverId;
  final String? recommendedUnitId;
  final String reason;

  factory AiDispatchRecommendation.fromJson(Map<String, dynamic> json) {
    return AiDispatchRecommendation(
      priorityLevel:
          AiPriorityLevel.fromApiValue(json['priority_level'] as String),
      recommendedVehicleType: AmbulanceVehicleType.fromApiValue(
        json['recommended_vehicle_type'] as String,
      ),
      recommendedDriverId: json['recommended_driver_id'] as String?,
      recommendedUnitId: json['recommended_unit_id'] as String?,
      reason: (json['reason'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'priority_level': priorityLevel.apiValue,
      'recommended_vehicle_type': recommendedVehicleType.apiValue,
      'recommended_driver_id': recommendedDriverId,
      'recommended_unit_id': recommendedUnitId,
      'reason': reason,
    };
  }
}

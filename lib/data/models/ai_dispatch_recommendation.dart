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
}

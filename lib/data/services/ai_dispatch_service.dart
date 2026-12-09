import '../../core/constants/app_enums.dart';
import '../models/ai_dispatch_recommendation.dart';
import '../models/ambulance_unit.dart';
import '../models/app_user.dart';

/// Contract for the AI Triage & Dispatch Recommendation engine.
/// Can be backed by a deterministic/ML local scorer or an external LLM API.
abstract class AiDispatchService {
  Future<AiDispatchRecommendation> analyzeAndRecommend({
    required ServiceCategory serviceCategory,
    required String notes,
    required String destinationAddress,
    required List<AppUser> availableDrivers,
    required List<AmbulanceUnit> availableUnits,
  });
}

/// Lightweight local baseline implementation combining keyword triage and
/// workload-balanced driver/unit matching. Ready for thesis evaluation or
/// replacement with a Gemini/ML-backed service.
class RuleBasedAiDispatchService implements AiDispatchService {
  static const List<String> _highUrgencyKeywords = [
    'darurat',
    'kritis',
    'segera',
    'icu',
    'oksigen',
    'cito',
    'rujukan cepat',
    'pejabat',
    'vip',
  ];

  static const List<String> _mediumUrgencyKeywords = [
    'jenazah',
    'meninggal',
    'rujukan',
    'kursi roda',
    'brankar',
    'prioritas',
  ];

  @override
  Future<AiDispatchRecommendation> analyzeAndRecommend({
    required ServiceCategory serviceCategory,
    required String notes,
    required String destinationAddress,
    required List<AppUser> availableDrivers,
    required List<AmbulanceUnit> availableUnits,
  }) async {
    final normalizedText =
        '${notes.toLowerCase()} ${destinationAddress.toLowerCase()}';

    final priority = _determinePriority(serviceCategory, normalizedText);
    final vehicleType = _determineVehicleType(serviceCategory);

    // Match the preferred vehicle type first, otherwise fallback to any available unit.
    final matchingUnits = availableUnits
        .where(
          (unit) =>
              unit.status == AmbulanceUnitStatus.available &&
              unit.vehicleType == vehicleType,
        )
        .toList();
    final fallbackUnits = availableUnits
        .where((unit) => unit.status == AmbulanceUnitStatus.available)
        .toList();
    final selectedUnit = matchingUnits.isNotEmpty
        ? matchingUnits.first
        : (fallbackUnits.isNotEmpty ? fallbackUnits.first : null);

    // Recommend active & available driver with the lowest daily trip count.
    final eligibleDrivers = availableDrivers
        .where(
          (u) => u.role == UserRole.driver && u.isActive && u.isAvailable,
        )
        .toList()
      ..sort((a, b) => a.todayTripCount.compareTo(b.todayTripCount));
    final selectedDriver =
        eligibleDrivers.isNotEmpty ? eligibleDrivers.first : null;

    final reasons = <String>[
      'Kategori "${serviceCategory.label}" dipetakan ke ${priority.label} dengan unit ${vehicleType.label}.',
      if (selectedDriver != null)
        'Supir ${selectedDriver.fullName} direkomendasikan karena status siap dengan beban terendah hari ini (${selectedDriver.todayTripCount} trip).'
      else
        'Belum ada supir berstatus siap saat ini.',
      if (selectedUnit == null) 'Belum ada unit ambulans tersedia saat ini.',
    ];

    return AiDispatchRecommendation(
      priorityLevel: priority,
      recommendedVehicleType: vehicleType,
      recommendedDriverId: selectedDriver?.id,
      recommendedUnitId: selectedUnit?.id,
      reason: reasons.join(' '),
    );
  }

  AiPriorityLevel _determinePriority(
    ServiceCategory category,
    String normalizedText,
  ) {
    if (category == ServiceCategory.vipReferral ||
        _highUrgencyKeywords.any(normalizedText.contains)) {
      return AiPriorityLevel.high;
    }
    if (category == ServiceCategory.deceased ||
        category == ServiceCategory.special ||
        _mediumUrgencyKeywords.any(normalizedText.contains)) {
      return AiPriorityLevel.medium;
    }
    return AiPriorityLevel.normal;
  }

  AmbulanceVehicleType _determineVehicleType(ServiceCategory category) {
    return switch (category) {
      ServiceCategory.deceased => AmbulanceVehicleType.hearse,
      ServiceCategory.vipReferral => AmbulanceVehicleType.vipReferral,
      ServiceCategory.discharge ||
      ServiceCategory.special =>
        AmbulanceVehicleType.transport,
    };
  }
}

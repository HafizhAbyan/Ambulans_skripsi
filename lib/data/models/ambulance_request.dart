import '../../core/constants/app_enums.dart';
import 'ai_dispatch_recommendation.dart';

class AmbulanceRequest {
  const AmbulanceRequest({
    required this.id,
    required this.requestCode,
    required this.wardId,
    required this.nurseId,
    required this.serviceCategory,
    required this.patientRefCode,
    required this.destinationAddress,
    required this.status,
    required this.createdAt,
    this.adminId,
    this.driverId,
    this.unitId,
    this.mapsReferUrl,
    this.notes = '',
    this.aiRecommendation,
    this.rejectionReason,
    this.completionNotes,
    this.assignedAt,
    this.completedAt,
  });

  final String id;
  final String requestCode;
  final String wardId;
  final String nurseId;
  final String? adminId;
  final String? driverId;
  final String? unitId;
  final ServiceCategory serviceCategory;

  /// Non-sensitive patient reference code (e.g., No. RM singkat) to preserve privacy.
  final String patientRefCode;
  final String destinationAddress;
  final String? mapsReferUrl;
  final String notes;
  final AiDispatchRecommendation? aiRecommendation;
  final RequestStatus status;
  final String? rejectionReason;
  final String? completionNotes;
  final DateTime createdAt;
  final DateTime? assignedAt;
  final DateTime? completedAt;

  AmbulanceRequest copyWith({
    String? adminId,
    String? driverId,
    String? unitId,
    AiDispatchRecommendation? aiRecommendation,
    RequestStatus? status,
    String? rejectionReason,
    String? completionNotes,
    DateTime? assignedAt,
    DateTime? completedAt,
  }) {
    return AmbulanceRequest(
      id: id,
      requestCode: requestCode,
      wardId: wardId,
      nurseId: nurseId,
      adminId: adminId ?? this.adminId,
      driverId: driverId ?? this.driverId,
      unitId: unitId ?? this.unitId,
      serviceCategory: serviceCategory,
      patientRefCode: patientRefCode,
      destinationAddress: destinationAddress,
      mapsReferUrl: mapsReferUrl,
      notes: notes,
      aiRecommendation: aiRecommendation ?? this.aiRecommendation,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      completionNotes: completionNotes ?? this.completionNotes,
      createdAt: createdAt,
      assignedAt: assignedAt ?? this.assignedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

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

  factory AmbulanceRequest.fromJson(Map<String, dynamic> json) {
    final rawAi = json['ai_recommendation'];
    final aiMap = rawAi is Map<String, dynamic>
        ? rawAi
        : rawAi is Map
            ? Map<String, dynamic>.from(rawAi)
            : null;

    return AmbulanceRequest(
      id: json['id'] as String,
      requestCode: json['request_code'] as String,
      wardId: json['ward_id'] as String,
      nurseId: json['nurse_id'] as String,
      adminId: json['admin_id'] as String?,
      driverId: json['driver_id'] as String?,
      unitId: json['unit_id'] as String?,
      serviceCategory:
          ServiceCategory.fromApiValue(json['service_category'] as String),
      patientRefCode: json['patient_ref_code'] as String,
      destinationAddress: json['destination_address'] as String,
      mapsReferUrl: json['maps_refer_url'] as String?,
      notes: (json['notes'] as String?) ?? '',
      aiRecommendation:
          aiMap != null ? AiDispatchRecommendation.fromJson(aiMap) : null,
      status: RequestStatus.fromApiValue(json['status'] as String),
      rejectionReason: json['rejection_reason'] as String?,
      completionNotes: json['completion_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      assignedAt: json['assigned_at'] != null
          ? DateTime.parse(json['assigned_at'] as String).toLocal()
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String).toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'request_code': requestCode,
      'ward_id': wardId,
      'nurse_id': nurseId,
      'admin_id': adminId,
      'driver_id': driverId,
      'unit_id': unitId,
      'service_category': serviceCategory.apiValue,
      'patient_ref_code': patientRefCode,
      'destination_address': destinationAddress,
      'maps_refer_url': mapsReferUrl,
      'notes': notes,
      'ai_recommendation': aiRecommendation?.toJson(),
      'status': status.apiValue,
      'rejection_reason': rejectionReason,
      'completion_notes': completionNotes,
      'created_at': createdAt.toUtc().toIso8601String(),
      'assigned_at': assignedAt?.toUtc().toIso8601String(),
      'completed_at': completedAt?.toUtc().toIso8601String(),
    };
  }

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

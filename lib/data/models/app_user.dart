import '../../core/constants/app_enums.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.wardId,
    this.isAvailable = true,
    this.isActive = true,
    this.todayTripCount = 0,
  });

  final String id;
  final String username;
  final String fullName;
  final UserRole role;
  final String? wardId;
  final bool isAvailable;
  final bool isActive;
  final int todayTripCount;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      username: json['username'] as String,
      fullName: json['full_name'] as String,
      role: UserRole.fromApiValue(json['role'] as String),
      wardId: json['ward_id'] as String?,
      isAvailable: (json['is_available'] as bool?) ?? true,
      isActive: (json['is_active'] as bool?) ?? true,
      todayTripCount: (json['today_trip_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'role': role.apiValue,
      'ward_id': wardId,
      'is_available': isAvailable,
      'is_active': isActive,
      'today_trip_count': todayTripCount,
    };
  }

  AppUser copyWith({
    String? username,
    String? fullName,
    UserRole? role,
    String? wardId,
    bool clearWardId = false,
    bool? isAvailable,
    bool? isActive,
    int? todayTripCount,
  }) {
    return AppUser(
      id: id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      wardId: clearWardId ? null : (wardId ?? this.wardId),
      isAvailable: isAvailable ?? this.isAvailable,
      isActive: isActive ?? this.isActive,
      todayTripCount: todayTripCount ?? this.todayTripCount,
    );
  }
}

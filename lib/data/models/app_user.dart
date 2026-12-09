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

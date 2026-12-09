import '../datasources/mock_data_source.dart';
import '../models/app_user.dart';
import '../models/ward.dart';

/// Contract for user authentication and session profile refresh.
abstract class AuthRepository {
  Future<AppUser?> login({
    required String username,
    required String password,
  });

  /// Returns `null` when password update succeeds, or a user-facing error message.
  Future<String?> changePassword({
    required String username,
    required String currentPassword,
    required String newPassword,
  });

  Future<AppUser?> getUserById(String userId);

  Future<Ward?> getWardById(String? wardId);

  Ward? findWardById(String? wardId);
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({required this.dataSource});

  final MockDataSource dataSource;

  @override
  Future<AppUser?> login({
    required String username,
    required String password,
  }) async {
    return dataSource.authenticate(username, password);
  }

  @override
  Future<String?> changePassword({
    required String username,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      return 'Kata sandi baru minimal 6 karakter.';
    }
    final changed = dataSource.changePassword(
      username: username,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (!changed) {
      return 'Kata sandi saat ini tidak sesuai.';
    }
    return null;
  }

  @override
  Future<AppUser?> getUserById(String userId) async {
    return dataSource.findUserById(userId);
  }

  @override
  Future<Ward?> getWardById(String? wardId) async {
    return dataSource.findWardById(wardId);
  }

  @override
  Ward? findWardById(String? wardId) => dataSource.findWardById(wardId);
}

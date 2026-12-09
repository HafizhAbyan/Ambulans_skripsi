import '../datasources/supabase_data_source.dart';
import '../models/app_user.dart';
import '../models/ward.dart';
import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({required this.dataSource});

  final SupabaseDataSource dataSource;

  @override
  Future<AppUser?> login({
    required String username,
    required String password,
  }) async {
    final trimmedUsername = username.trim();
    if (trimmedUsername.isEmpty || password.isEmpty) {
      return null;
    }

    final row = await dataSource.client
        .from('users')
        .select()
        .eq('username', trimmedUsername)
        .maybeSingle();

    if (row == null) return null;
    final storedPassword = row['password'] as String?;
    final isActive = (row['is_active'] as bool?) ?? true;
    if (!isActive || storedPassword != password) {
      return null;
    }

    final user = AppUser.fromJson(Map<String, dynamic>.from(row));
    dataSource.upsertUser(user);
    await dataSource.syncMasterCache();
    return user;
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

    final trimmedUsername = username.trim();
    final row = await dataSource.client
        .from('users')
        .select('id, password')
        .eq('username', trimmedUsername)
        .maybeSingle();

    if (row == null || row['password'] != currentPassword) {
      return 'Kata sandi saat ini tidak sesuai.';
    }

    await dataSource.client
        .from('users')
        .update({'password': newPassword})
        .eq('id', row['id'] as String);
    return null;
  }

  @override
  Future<AppUser?> getUserById(String userId) async {
    final row = await dataSource.client
        .from('users')
        .select(SupabaseDataSource.userPublicColumns)
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;

    final user = AppUser.fromJson(Map<String, dynamic>.from(row));
    dataSource.upsertUser(user);
    return user;
  }

  @override
  Future<Ward?> getWardById(String? wardId) async {
    if (wardId == null) return null;
    final row = await dataSource.client
        .from('wards')
        .select()
        .eq('id', wardId)
        .maybeSingle();
    if (row == null) return null;

    final ward = Ward.fromJson(Map<String, dynamic>.from(row));
    dataSource.upsertWard(ward);
    return ward;
  }

  @override
  Ward? findWardById(String? wardId) => dataSource.findWardById(wardId);
}

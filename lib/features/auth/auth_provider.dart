import 'package:flutter/foundation.dart';

import '../../data/datasources/mock_data_source.dart';
import '../../data/models/app_user.dart';
import '../../data/models/ward.dart';
import '../../data/repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthRepository? authRepository,
    MockDataSource? dataSource,
  })  : assert(
          authRepository != null || dataSource != null,
          'AuthProvider membutuhkan authRepository atau dataSource.',
        ),
        _authRepository =
            authRepository ?? MockAuthRepository(dataSource: dataSource!);

  final AuthRepository _authRepository;

  AppUser? _currentUser;
  Ward? _currentWard;
  bool _isLoading = false;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  Ward? get currentWard =>
      _currentWard ?? _authRepository.findWardById(_currentUser?.wardId);

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authRepository.login(
        username: username,
        password: password,
      );
      if (user == null) {
        _errorMessage = 'Username atau kata sandi tidak valid.';
        return false;
      }

      _currentUser = user;
      _currentWard = await _authRepository.getWardById(user.wardId);
      _errorMessage = null;
      return true;
    } catch (_) {
      _errorMessage =
          'Tidak dapat terhubung ke server demo. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    if (newPassword.length < 6) {
      return 'Kata sandi baru minimal 6 karakter.';
    }

    try {
      return await _authRepository.changePassword(
        username: user.username,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } catch (_) {
      return 'Tidak dapat terhubung ke server demo. Periksa koneksi internet Anda.';
    }
  }

  Future<void> refreshCurrentUser() async {
    final current = _currentUser;
    if (current == null) return;
    try {
      final latest = await _authRepository.getUserById(current.id);
      if (latest != null) {
        _currentUser = latest;
        _currentWard = await _authRepository.getWardById(latest.wardId);
        notifyListeners();
      }
    } catch (_) {
      // Keep cached user if refresh fails during temporary connectivity drop.
    }
  }

  void logout() {
    _currentUser = null;
    _currentWard = null;
    _errorMessage = null;
    notifyListeners();
  }
}

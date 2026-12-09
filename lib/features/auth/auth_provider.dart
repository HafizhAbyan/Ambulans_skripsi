import 'package:flutter/foundation.dart';

import '../../data/datasources/mock_data_source.dart';
import '../../data/models/app_user.dart';
import '../../data/models/ward.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({required this.dataSource});

  final MockDataSource dataSource;

  AppUser? _currentUser;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  Ward? get currentWard => dataSource.findWardById(_currentUser?.wardId);

  bool login({required String username, required String password}) {
    final user = dataSource.authenticate(username, password);
    if (user == null) {
      _errorMessage = 'Username atau kata sandi tidak valid.';
      notifyListeners();
      return false;
    }

    _currentUser = user;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  String? changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    if (_currentUser == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    if (newPassword.length < 6) {
      return 'Kata sandi baru minimal 6 karakter.';
    }
    final changed = dataSource.changePassword(
      username: _currentUser!.username,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (!changed) {
      return 'Kata sandi saat ini tidak sesuai.';
    }
    return null;
  }

  void refreshCurrentUser() {
    final current = _currentUser;
    if (current == null) return;
    final latest = dataSource.findUserById(current.id);
    if (latest != null) {
      _currentUser = latest;
      notifyListeners();
    }
  }

  void logout() {
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }
}

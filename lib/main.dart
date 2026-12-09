import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_enums.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/mock_data_source.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/chat_repository.dart';
import 'data/repositories/request_repository.dart';
import 'data/services/ai_dispatch_service.dart';
import 'features/admin/admin_home_screen.dart';
import 'features/admin/admin_provider.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/driver/driver_home_screen.dart';
import 'features/driver/driver_task_provider.dart';
import 'features/nurse/nurse_home_screen.dart';
import 'features/nurse/nurse_request_provider.dart';

void main() {
  final mockDataSource = MockDataSource();
  runApp(RsudAmbulanceApp(dataSource: mockDataSource));
}

class RsudAmbulanceApp extends StatelessWidget {
  const RsudAmbulanceApp({super.key, required this.dataSource});

  final MockDataSource dataSource;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MockDataSource>.value(value: dataSource),
        Provider<AiDispatchService>(
          create: (_) => RuleBasedAiDispatchService(),
        ),
        Provider<RequestRepository>(
          create: (context) => MockRequestRepository(
            dataSource: dataSource,
            aiDispatchService: context.read<AiDispatchService>(),
          ),
        ),
        Provider<ChatRepository>(
          create: (_) => MockChatRepository(dataSource: dataSource),
        ),
        Provider<AdminRepository>(
          create: (_) => MockAdminRepository(dataSource: dataSource),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(dataSource: dataSource),
        ),
        ChangeNotifierProvider<NurseRequestProvider>(
          create: (context) => NurseRequestProvider(
            requestRepository: context.read<RequestRepository>(),
            chatRepository: context.read<ChatRepository>(),
          ),
        ),
        ChangeNotifierProvider<AdminProvider>(
          create: (context) => AdminProvider(
            requestRepository: context.read<RequestRepository>(),
            adminRepository: context.read<AdminRepository>(),
          ),
        ),
        ChangeNotifierProvider<DriverTaskProvider>(
          create: (context) => DriverTaskProvider(
            requestRepository: context.read<RequestRepository>(),
            chatRepository: context.read<ChatRepository>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'RSUD Ambulans Monitor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _RoleRouter(),
      ),
    );
  }
}

class _RoleRouter extends StatelessWidget {
  const _RoleRouter();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    return switch (user.role) {
      UserRole.nurse => const NurseHomeScreen(),
      UserRole.admin => const AdminHomeScreen(),
      UserRole.driver => const DriverHomeScreen(),
    };
  }
}

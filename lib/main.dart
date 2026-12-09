import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/config/demo_control_service.dart';
import 'core/constants/app_enums.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/mock_data_source.dart';
import 'data/datasources/supabase_data_source.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/chat_repository.dart';
import 'data/repositories/request_repository.dart';
import 'data/repositories/supabase_admin_repository.dart';
import 'data/repositories/supabase_auth_repository.dart';
import 'data/repositories/supabase_chat_repository.dart';
import 'data/repositories/supabase_request_repository.dart';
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
  final config = AppConfig.fromEnvironment();
  if (config.isSupabaseConfigured) {
    final supabaseDataSource = SupabaseDataSource(
      supabaseUrl: config.supabaseUrl,
      supabaseAnonKey: config.supabaseAnonKey,
    )..startRealtime();
    runApp(
      RsudAmbulanceApp(
        config: config,
        supabaseDataSource: supabaseDataSource,
      ),
    );
    return;
  }

  final mockDataSource = MockDataSource();
  runApp(
    RsudAmbulanceApp(
      config: config,
      dataSource: mockDataSource,
    ),
  );
}

class RsudAmbulanceApp extends StatelessWidget {
  const RsudAmbulanceApp({
    super.key,
    this.dataSource,
    this.supabaseDataSource,
    this.config = const AppConfig.mock(),
  });

  final MockDataSource? dataSource;
  final SupabaseDataSource? supabaseDataSource;
  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final useSupabase =
        supabaseDataSource != null && config.isSupabaseConfigured;
    final aiDispatchService = RuleBasedAiDispatchService();

    late final AuthRepository authRepository;
    late final RequestRepository requestRepository;
    late final ChatRepository chatRepository;
    late final AdminRepository adminRepository;
    late final DemoControlService demoControlService;

    if (useSupabase) {
      final remote = supabaseDataSource!;
      authRepository = SupabaseAuthRepository(dataSource: remote);
      requestRepository = SupabaseRequestRepository(
        dataSource: remote,
        aiDispatchService: aiDispatchService,
      );
      chatRepository = SupabaseChatRepository(dataSource: remote);
      adminRepository = SupabaseAdminRepository(dataSource: remote);
      demoControlService = DemoControlService(
        onResetDemoData: remote.resetDemoData,
        tableChanges: remote.tableChanges,
      );
    } else {
      final local = dataSource ?? MockDataSource();
      authRepository = MockAuthRepository(dataSource: local);
      requestRepository = MockRequestRepository(
        dataSource: local,
        aiDispatchService: aiDispatchService,
      );
      chatRepository = MockChatRepository(dataSource: local);
      adminRepository = MockAdminRepository(dataSource: local);
      demoControlService = const DemoControlService();
    }

    return MultiProvider(
      providers: [
        Provider<AppConfig>.value(value: config),
        Provider<DemoControlService>.value(value: demoControlService),
        Provider<AiDispatchService>.value(value: aiDispatchService),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<RequestRepository>.value(value: requestRepository),
        Provider<ChatRepository>.value(value: chatRepository),
        Provider<AdminRepository>.value(value: adminRepository),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(authRepository: authRepository),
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

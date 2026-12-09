import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsud_ambulance_app/core/constants/app_enums.dart';
import 'package:rsud_ambulance_app/data/datasources/mock_data_source.dart';
import 'package:rsud_ambulance_app/data/services/ai_dispatch_service.dart';
import 'package:rsud_ambulance_app/main.dart';

void main() {
  testWidgets('Menampilkan halaman login dan mengarahkan role Admin', (
    WidgetTester tester,
  ) async {
    final dataSource = MockDataSource();
    await tester.pumpWidget(RsudAmbulanceApp(dataSource: dataSource));

    expect(find.text('RSUD Ambulans Monitor'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username / NIP'),
      'admin_rsud',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      '123456',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Bapak Hendra (Admin Dispatcher)'), findsOneWidget);
    expect(find.text('Operasional'), findsOneWidget);
    expect(find.text('Master Data'), findsOneWidget);
  });

  test('RuleBasedAiDispatchService memprioritaskan rujukan VIP dan supir beban terendah', () async {
    final dataSource = MockDataSource();
    final service = RuleBasedAiDispatchService();

    final result = await service.analyzeAndRecommend(
      serviceCategory: ServiceCategory.vipReferral,
      notes: 'Rujukan cepat pejabat ke RS pusat dengan oksigen.',
      destinationAddress: 'RSUPN Jakarta Pusat',
      availableDrivers: dataSource.users,
      availableUnits: dataSource.units,
    );

    expect(result.priorityLevel, AiPriorityLevel.high);
    expect(result.recommendedVehicleType, AmbulanceVehicleType.vipReferral);
    expect(result.recommendedDriverId, 'user-driver-1');
    expect(result.recommendedUnitId, 'unit-3');
  });
}

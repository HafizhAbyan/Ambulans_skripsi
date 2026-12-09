import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsud_ambulance_app/core/constants/app_enums.dart';
import 'package:rsud_ambulance_app/data/datasources/mock_data_source.dart';
import 'package:rsud_ambulance_app/data/repositories/admin_repository.dart';
import 'package:rsud_ambulance_app/data/repositories/request_repository.dart';
import 'package:rsud_ambulance_app/data/services/ai_dispatch_service.dart';
import 'package:rsud_ambulance_app/main.dart';

void main() {
  group('MockRequestRepository Admin Operations', () {
    test(
      'assignRequest assigns pending request, marks unit inUse, increments driver trip, and rejects invalid states',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        final assigned = await repository.assignRequest(
          requestId: 'req-1',
          adminId: 'user-admin-1',
          driverId: 'user-driver-1',
          unitId: 'unit-1',
        );

        expect(assigned.status, RequestStatus.assigned);
        expect(assigned.adminId, 'user-admin-1');
        expect(assigned.driverId, 'user-driver-1');
        expect(assigned.unitId, 'unit-1');
        expect(assigned.assignedAt, isNotNull);

        expect(
          dataSource.findUnitById('unit-1')?.status,
          AmbulanceUnitStatus.inUse,
        );
        expect(dataSource.findUserById('user-driver-1')?.todayTripCount, 2);

        // Cannot assign an already assigned request
        expect(
          () => repository.assignRequest(
            requestId: 'req-1',
            adminId: 'user-admin-1',
            driverId: 'user-driver-2',
            unitId: 'unit-2',
          ),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'rejectRequest validates non-empty reason and transitions pending to rejected',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        expect(
          () => repository.rejectRequest(
            requestId: 'req-1',
            adminId: 'user-admin-1',
            rejectionReason: '   ',
          ),
          throwsA(isA<ArgumentError>()),
        );

        final rejected = await repository.rejectRequest(
          requestId: 'req-1',
          adminId: 'user-admin-1',
          rejectionReason: 'Unit sedang perawatan berkala.',
        );

        expect(rejected.status, RequestStatus.rejected);
        expect(rejected.rejectionReason, 'Unit sedang perawatan berkala.');
      },
    );

    test(
      'refreshAiRecommendation updates recommendation for pending request',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        // Make unit-1 unavailable so AI picks another available unit
        final unit1Index = dataSource.units.indexWhere((u) => u.id == 'unit-1');
        dataSource.units[unit1Index] = dataSource.units[unit1Index].copyWith(
          status: AmbulanceUnitStatus.maintenance,
        );

        final refreshed = await repository.refreshAiRecommendation('req-1');
        expect(refreshed.aiRecommendation, isNotNull);
        expect(refreshed.aiRecommendation!.recommendedUnitId, isNot('unit-1'));
      },
    );
  });

  group('MockAdminRepository Master Data CRUD', () {
    test(
      'creates, updates, and deletes users, wards, and units with integrity guards',
      () async {
        final dataSource = MockDataSource();
        final adminRepo = MockAdminRepository(dataSource: dataSource);

        // Ward CRUD
        final createdWard = await adminRepo.createWard(
          name: 'Bangsal Dahlia',
          floor: 'Lt. 1',
          building: 'Gedung C',
        );
        expect(createdWard.id, 'ward-4');

        final updatedWard = await adminRepo.updateWard(
          id: createdWard.id,
          name: 'Bangsal Dahlia Baru',
          floor: 'Lt. 2',
          building: 'Gedung C',
        );
        expect(updatedWard.name, 'Bangsal Dahlia Baru');

        // User CRUD + login verification
        final createdNurse = await adminRepo.createUser(
          username: 'perawat_dahlia',
          password: 'password123',
          fullName: 'Ns. Dewi Lestari',
          role: UserRole.nurse,
          wardId: createdWard.id,
        );
        expect(
          dataSource.authenticate('perawat_dahlia', 'password123'),
          isNotNull,
        );

        // Cannot delete ward referenced by active nurse
        expect(
          () => adminRepo.deleteWard(createdWard.id),
          throwsA(isA<StateError>()),
        );

        // Cannot delete self
        expect(
          () => adminRepo.deleteUser(
            id: 'user-admin-1',
            currentAdminId: 'user-admin-1',
          ),
          throwsA(isA<StateError>()),
        );

        // Delete nurse, then delete ward succeeds
        await adminRepo.deleteUser(
          id: createdNurse.id,
          currentAdminId: 'user-admin-1',
        );
        await adminRepo.deleteWard(createdWard.id);
        expect(dataSource.findWardById(createdWard.id), isNull);

        // Unit CRUD
        final createdUnit = await adminRepo.createUnit(
          plateNumber: 'b 1999 rsu',
          vehicleType: AmbulanceVehicleType.transport,
        );
        expect(createdUnit.plateNumber, 'B 1999 RSU');

        final updatedUnit = await adminRepo.updateUnit(
          id: createdUnit.id,
          plateNumber: 'B 1999 RSU',
          vehicleType: AmbulanceVehicleType.vipReferral,
          status: AmbulanceUnitStatus.maintenance,
        );
        expect(updatedUnit.vehicleType, AmbulanceVehicleType.vipReferral);
        expect(updatedUnit.status, AmbulanceUnitStatus.maintenance);

        // Cannot delete unit currently inUse (unit-4)
        expect(
          () => adminRepo.deleteUnit('unit-4'),
          throwsA(isA<StateError>()),
        );

        await adminRepo.deleteUnit(createdUnit.id);
        expect(dataSource.findUnitById(createdUnit.id), isNull);
      },
    );
  });

  group('Role Admin Dispatcher 4-Tab E2E Widget Flow', () {
    testWidgets(
      'beranda, chart toggle, AI dispatch assignment, operational filter sheet, master data CRUD, and profil logout',
      (WidgetTester tester) async {
        final dataSource = MockDataSource();
        await tester.pumpWidget(RsudAmbulanceApp(dataSource: dataSource));

        Future<void> scrollToAndVerify(Finder finder, {double delta = 250}) async {
          if (finder.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              finder,
              delta,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
          }
          expect(finder, findsWidgets);
        }

        Future<void> ensureAndTap(Finder finder, {double delta = 250}) async {
          await scrollToAndVerify(finder, delta: delta);
          await Scrollable.ensureVisible(
            tester.element(finder.first),
            alignment: 0.4,
          );
          await tester.pumpAndSettle();
          await tester.tap(finder.first);
          await tester.pumpAndSettle();
        }

        // 1. Login as Admin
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
        expect(find.text('1 Permintaan Menunggu'), findsOneWidget);

        // Toggle chart segment
        await ensureAndTap(find.text('Prioritas AI'));
        expect(find.text('Tinggi'), findsOneWidget);

        // 2. Open pending request from Beranda and assign via AI recommendation
        await ensureAndTap(find.text('AMB-2026-001'));
        expect(find.text('Rekomendasi AI Dispatcher'), findsOneWidget);

        await ensureAndTap(find.text('Setujui & Tugaskan'));
        expect(
          find.text('Permintaan AMB-2026-001 berhasil ditugaskan.'),
          findsOneWidget,
        );
        await scrollToAndVerify(find.text('Supir Ditugaskan'), delta: -250);

        await tester.pageBack();
        await tester.pumpAndSettle();

        // After assignment, pending queue is 0
        await scrollToAndVerify(find.text('Antrean Terkendali'), delta: -250);

        // 3. Operasional tab search & filter modal bottom sheet
        await tester.tap(find.text('Operasional'));
        await tester.pumpAndSettle();

        expect(find.text('Operasional & Antrean'), findsOneWidget);
        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();

        expect(find.text('Filter Operasional'), findsOneWidget);
        await tester.tap(find.text('Jenazah'));
        await tester.pumpAndSettle();
        expect(find.text('Tampilkan 1 Pesanan'), findsOneWidget);

        await tester.tap(find.text('Tampilkan 1 Pesanan'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-003'), findsOneWidget);
        expect(find.text('AMB-2026-001'), findsNothing);

        // 4. Master Data tab: switch segment to Unit Ambulans & add unit via FAB
        await tester.tap(find.text('Master Data'));
        await tester.pumpAndSettle();

        expect(find.text('Master Data RSUD'), findsOneWidget);
        await tester.tap(find.text('Unit Ambulans (4)'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        expect(find.text('Tambah Unit Ambulans'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor Polisi / Pelat'),
          'B 1905 RSU',
        );
        await tester.tap(find.text('Tambah Unit'));
        await tester.pumpAndSettle();

        expect(find.text('B 1905 RSU'), findsOneWidget);
        expect(find.text('Unit Ambulans (5)'), findsOneWidget);

        // Wait for the SnackBar to dismiss before tapping Profil logout
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // 5. Profil tab & Logout
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        await ensureAndTap(find.text('Keluar dari Akun'));
        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk'), findsOneWidget);
      },
    );
  });
}

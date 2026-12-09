import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsud_ambulance_app/core/constants/app_enums.dart';
import 'package:rsud_ambulance_app/data/datasources/mock_data_source.dart';
import 'package:rsud_ambulance_app/data/repositories/request_repository.dart';
import 'package:rsud_ambulance_app/data/services/ai_dispatch_service.dart';
import 'package:rsud_ambulance_app/main.dart';

void main() {
  group('MockRequestRepository Driver Operations', () {
    test(
      'updateDriverTaskStatus executes step-by-step lifecycle and releases ambulance unit on completion',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        await repository.assignRequest(
          requestId: 'req-1',
          adminId: 'user-admin-1',
          driverId: 'user-driver-1',
          unitId: 'unit-1',
        );
        expect(
          dataSource.findUnitById('unit-1')?.status,
          AmbulanceUnitStatus.inUse,
        );

        final onPickup = await repository.updateDriverTaskStatus(
          requestId: 'req-1',
          driverId: 'user-driver-1',
          nextStatus: RequestStatus.onPickup,
        );
        expect(onPickup.status, RequestStatus.onPickup);

        final inTransit = await repository.updateDriverTaskStatus(
          requestId: 'req-1',
          driverId: 'user-driver-1',
          nextStatus: RequestStatus.inTransit,
        );
        expect(inTransit.status, RequestStatus.inTransit);

        final completed = await repository.updateDriverTaskStatus(
          requestId: 'req-1',
          driverId: 'user-driver-1',
          nextStatus: RequestStatus.completed,
          completionNotes: 'Pasien diterima pihak keluarga dengan baik.',
        );
        expect(completed.status, RequestStatus.completed);
        expect(completed.completedAt, isNotNull);
        expect(
          completed.completionNotes,
          'Pasien diterima pihak keluarga dengan baik.',
        );
        expect(
          dataSource.findUnitById('unit-1')?.status,
          AmbulanceUnitStatus.available,
        );
      },
    );

    test(
      'updateDriverTaskStatus rejects skipped steps, wrong driver, terminal states, and empty completion notes',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        // req-2 is currently onPickup for user-driver-1: cannot jump to completed
        expect(
          () => repository.updateDriverTaskStatus(
            requestId: 'req-2',
            driverId: 'user-driver-1',
            nextStatus: RequestStatus.completed,
            completionNotes: 'Selesai',
          ),
          throwsA(isA<StateError>()),
        );

        // Wrong driver cannot update req-2
        expect(
          () => repository.updateDriverTaskStatus(
            requestId: 'req-2',
            driverId: 'user-driver-2',
            nextStatus: RequestStatus.inTransit,
          ),
          throwsA(isA<StateError>()),
        );

        // Terminal req-3 cannot transition
        expect(
          () => repository.updateDriverTaskStatus(
            requestId: 'req-3',
            driverId: 'user-driver-2',
            nextStatus: RequestStatus.completed,
            completionNotes: 'Ulang',
          ),
          throwsA(isA<StateError>()),
        );

        // Move req-2 to inTransit, then reject blank completionNotes
        await repository.updateDriverTaskStatus(
          requestId: 'req-2',
          driverId: 'user-driver-1',
          nextStatus: RequestStatus.inTransit,
        );
        expect(
          () => repository.updateDriverTaskStatus(
            requestId: 'req-2',
            driverId: 'user-driver-1',
            nextStatus: RequestStatus.completed,
            completionNotes: '   ',
          ),
          throwsA(isA<ArgumentError>()),
        );
      },
    );

    test(
      'updateDriverAvailability toggles driver readiness and affects AI dispatch recommendation',
      () async {
        final dataSource = MockDataSource();
        final aiService = RuleBasedAiDispatchService();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: aiService,
        );

        final updated = await repository.updateDriverAvailability(
          driverId: 'user-driver-1',
          isAvailable: false,
        );
        expect(updated.isAvailable, isFalse);

        final recommendation = await aiService.analyzeAndRecommend(
          serviceCategory: ServiceCategory.discharge,
          notes: 'Pemulangan pasien rawat inap',
          destinationAddress: 'Jl. Merdeka No. 10',
          availableDrivers: dataSource.users,
          availableUnits: dataSource.units,
        );
        expect(recommendation.recommendedDriverId, 'user-driver-2');
      },
    );
  });

  group('Role Supir 4-Tab E2E Widget Flow', () {
    testWidgets(
      'beranda, toggle ketersediaan, chart toggle, daftar tugas search/filter, step-by-step status, chat, dan profil',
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

        // 1. Login as Driver (supir_budi)
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username / NIP'),
          'supir_budi',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi'),
          '123456',
        );
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        // Beranda checks: 4 tabs, no logout/refresh icons in header/AppBar
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Tugas'), findsOneWidget);
        expect(find.text('Pesan'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);
        expect(find.byIcon(Icons.logout), findsNothing);
        expect(find.byIcon(Icons.refresh), findsNothing);

        expect(find.text('Budi Santoso'), findsWidgets);
        expect(find.text('Tugas Aktif: AMB-2026-002'), findsOneWidget);
        expect(find.text('Supir Ambulans • Siap Bertugas'), findsOneWidget);

        // Toggle driver availability via quick action
        await ensureAndTap(find.text('Istirahat'));
        expect(find.text('Supir Ambulans • Tidak Bertugas'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));

        await ensureAndTap(find.text('Siap Tugas'));
        expect(find.text('Supir Ambulans • Siap Bertugas'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // Toggle chart mode from Status to Kategori and back
        await ensureAndTap(find.text('Kategori'));
        expect(find.text('Rawat Inap'), findsWidgets);
        await ensureAndTap(find.text('Status'));
        expect(find.text('Penjemputan'), findsWidgets);

        // 2. Navigate to Tugas tab via 'Lihat Semua'
        await ensureAndTap(find.text('Lihat Semua'));
        expect(find.text('Daftar Tugas'), findsOneWidget);
        expect(find.text('AMB-2026-002'), findsOneWidget);

        // Open single-row Filter Bottom Sheet -> select Rujukan VIP & Tinggi
        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Filter Tugas'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Rujukan VIP'));
        await tester.pumpAndSettle();
        expect(find.text('Tampilkan 1 Tugas'), findsOneWidget);

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();
        expect(find.text('Tampilkan 1 Tugas'), findsOneWidget);
        await tester.tap(find.text('Tampilkan 1 Tugas'));
        await tester.pumpAndSettle();

        // Capsule search test
        await tester.enterText(
          find.widgetWithText(
            TextField,
            'Cari kode, No. RM, bangsal, atau tujuan...',
          ),
          'TIDAKADA',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Tidak ada tugas yang sesuai dengan pencarian atau filter.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-002'), findsOneWidget);

        // Status filter chip test
        await ensureAndTap(find.widgetWithText(ChoiceChip, 'Selesai'));
        expect(find.text('AMB-2026-002'), findsNothing);
        await ensureAndTap(find.widgetWithText(ChoiceChip, 'Semua'));
        expect(find.text('AMB-2026-002'), findsOneWidget);

        // 3. Open task detail AMB-2026-002 (currently onPickup)
        await ensureAndTap(find.text('AMB-2026-002'));
        expect(find.text('Detail Tugas & Lokasi'), findsOneWidget);

        // Verify Maps refer link button is present and enabled
        final mapsButtonFinder = find.text('Buka Navigasi Google Maps');
        await scrollToAndVerify(mapsButtonFinder);

        // Step-by-step: onPickup -> inTransit
        await ensureAndTap(find.text('Mulai Perjalanan ke Tujuan'));
        expect(find.text('Mulai Perjalanan ke Tujuan?'), findsOneWidget);
        await tester.tap(find.text('Ya, Mulai Perjalanan'));
        await tester.pumpAndSettle();
        await scrollToAndVerify(find.text('Dalam Perjalanan'), delta: -250);
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // Open chat with Nurse while task is active
        await ensureAndTap(find.text('Chat dengan Perawat'));
        expect(find.text('Chat Pesanan'), findsOneWidget);
        expect(find.text('Chat Aktif'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Pasien sudah di dalam ambulans menuju RSCM.',
        );
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();
        expect(
          find.text('Pasien sudah di dalam ambulans menuju RSCM.'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Complete task: inTransit -> completed with validation check
        await ensureAndTap(find.text('Selesaikan Tugas'));
        expect(find.text('Selesaikan AMB-2026-002'), findsOneWidget);

        // Empty notes validation
        await tester.tap(find.text('Simpan & Selesai'));
        await tester.pumpAndSettle();
        expect(find.text('Catatan penyelesaian wajib diisi'), findsOneWidget);

        // Use quick template chip and submit
        await tester.tap(find.text('Pasien diserahkan ke RS rujukan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Simpan & Selesai'));
        await tester.pumpAndSettle();

        expect(
          dataSource.findUnitById('unit-4')?.status,
          AmbulanceUnitStatus.available,
        );
        await scrollToAndVerify(find.text('Lihat Arsip Chat'));
        await tester.pumpAndSettle(const Duration(seconds: 5));

        await tester.pageBack();
        await tester.pumpAndSettle();

        // 4. Switch to Pesan tab and verify archive read-only chat
        await tester.tap(find.text('Pesan'));
        await tester.pumpAndSettle();
        expect(find.text('Pesan Perawat'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Arsip'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-002'), findsOneWidget);
        expect(
          find.text('Pasien sudah di dalam ambulans menuju RSCM.'),
          findsOneWidget,
        );

        await ensureAndTap(find.text('AMB-2026-002'));
        expect(find.text('Arsip (Read-Only)'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 5. Switch to Profil tab & Logout
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Profil Akun'), findsOneWidget);
        expect(find.text('Siap Bertugas'), findsOneWidget);
        expect(find.text('1 trip'), findsOneWidget);

        await ensureAndTap(find.text('Keluar dari Akun'));
        expect(find.text('Keluar dari Aplikasi?'), findsOneWidget);
        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk'), findsOneWidget);
      },
    );
  });
}

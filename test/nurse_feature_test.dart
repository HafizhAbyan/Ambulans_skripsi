import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsud_ambulance_app/core/constants/app_enums.dart';
import 'package:rsud_ambulance_app/data/datasources/mock_data_source.dart';
import 'package:rsud_ambulance_app/data/repositories/chat_repository.dart';
import 'package:rsud_ambulance_app/data/repositories/request_repository.dart';
import 'package:rsud_ambulance_app/data/services/ai_dispatch_service.dart';
import 'package:rsud_ambulance_app/features/auth/auth_provider.dart';
import 'package:rsud_ambulance_app/main.dart';

void main() {
  group('MockRequestRepository', () {
    test(
      'createRequest generates sequential code, runs AI triage, and filters by wardId',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        final created = await repository.createRequest(
          wardId: 'ward-1',
          nurseId: 'user-nurse-1',
          serviceCategory: ServiceCategory.vipReferral,
          patientRefCode: 'RM-2026-0888',
          destinationAddress: 'RSUPN Dr. Cipto Mangunkusumo',
          notes: 'Pasien cito butuh oksigen segera.',
        );

        expect(created.id, 'req-5');
        expect(created.requestCode, 'AMB-${DateTime.now().year}-005');
        expect(created.status, RequestStatus.pending);
        expect(created.aiRecommendation, isNotNull);
        expect(created.aiRecommendation!.priorityLevel, AiPriorityLevel.high);

        final wardRequests = await repository.getRequests(wardId: 'ward-1');
        expect(wardRequests.any((r) => r.id == created.id), isTrue);
      },
    );

    test(
      'cancelRequest transitions pending to cancelled and rejects non-pending requests',
      () async {
        final dataSource = MockDataSource();
        final repository = MockRequestRepository(
          dataSource: dataSource,
          aiDispatchService: RuleBasedAiDispatchService(),
        );

        final cancelled = await repository.cancelRequest('req-1');
        expect(cancelled.status, RequestStatus.cancelled);

        expect(
          () => repository.cancelRequest('req-2'),
          throwsA(isA<StateError>()),
        );
      },
    );
  });

  group('MockChatRepository', () {
    test(
      'sendMessage succeeds when chat is open, throws StateError when completed, and getLatestMessages returns newest per request',
      () async {
        final dataSource = MockDataSource();
        final chatRepository = MockChatRepository(dataSource: dataSource);
        final nurse = dataSource.findUserById('user-nurse-1')!;

        final sent = await chatRepository.sendMessage(
          requestId: 'req-2',
          sender: nurse,
          messageText: 'Pasien sudah berada di lobi utama.',
        );

        expect(sent.requestId, 'req-2');
        expect(sent.senderId, nurse.id);

        final messages = await chatRepository.getMessages('req-2');
        expect(messages.last.messageText, 'Pasien sudah berada di lobi utama.');

        final latestMap = await chatRepository.getLatestMessages(['req-2', 'req-3']);
        expect(
          latestMap['req-2']?.messageText,
          'Pasien sudah berada di lobi utama.',
        );
        expect(
          latestMap['req-3']?.messageText,
          'Terima kasih banyak Pak Agus atas bantuannya.',
        );

        expect(
          () => chatRepository.sendMessage(
            requestId: 'req-3',
            sender: nurse,
            messageText: 'Pesan ke arsip.',
          ),
          throwsA(isA<StateError>()),
        );
      },
    );
  });

  group('AuthProvider changePassword', () {
    test(
      'validates current password and updates credentials for subsequent login',
      () async {
        final dataSource = MockDataSource();
        final auth = AuthProvider(dataSource: dataSource);

        expect(
          await auth.login(username: 'perawat_melati', password: '123456'),
          isTrue,
        );

        final wrongCurrent = await auth.changePassword(
          currentPassword: 'salah',
          newPassword: 'passwordBaru',
        );
        expect(wrongCurrent, isNotNull);

        final success = await auth.changePassword(
          currentPassword: '123456',
          newPassword: 'passwordBaru',
        );
        expect(success, isNull);

        auth.logout();
        expect(
          await auth.login(username: 'perawat_melati', password: '123456'),
          isFalse,
        );
        expect(
          await auth.login(username: 'perawat_melati', password: 'passwordBaru'),
          isTrue,
        );
      },
    );
  });

  group('Role Perawat 4-Tab E2E Widget Flow', () {
    testWidgets(
      'beranda, chart toggle, shortcut create, riwayat search/filter/cancel, pesan tab, and profil tab',
      (WidgetTester tester) async {
        final dataSource = MockDataSource();
        await tester.pumpWidget(RsudAmbulanceApp(dataSource: dataSource));

        Future<void> ensureAndTap(Finder finder) async {
          await Scrollable.ensureVisible(
            tester.element(finder),
            alignment: 0.4,
          );
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        // 1. Login as Nurse
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username / NIP'),
          'perawat_melati',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi'),
          '123456',
        );
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        // Beranda checks: 4 navbar items, no logout/refresh icons in header, Hero CTA & 4 shortcuts
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Riwayat'), findsOneWidget);
        expect(find.text('Pesan'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);
        expect(find.byIcon(Icons.logout), findsNothing);
        expect(find.byIcon(Icons.refresh), findsNothing);
        expect(find.text('Bangsal Melati (Gedung A - Lt. 2)'), findsOneWidget);
        expect(find.text('Ajukan'), findsOneWidget);
        expect(find.text('Rawat Inap'), findsWidgets);
        expect(find.text('Jenazah'), findsWidgets);
        expect(find.text('Rujukan VIP'), findsWidgets);
        expect(find.text('Khusus'), findsWidgets);
        expect(find.text('Ringkasan Distribusi'), findsOneWidget);

        // Toggle chart mode from Kategori to Status and back
        await ensureAndTap(find.text('Status'));
        expect(find.text('Tolak/Batal'), findsOneWidget);
        await ensureAndTap(find.text('Kategori'));
        expect(find.text('Rawat Inap'), findsWidgets);

        // Use quick category shortcut 'Rujukan VIP' to open pre-selected form
        await ensureAndTap(find.text('Rujukan VIP').first);
        expect(find.text('Buat Request Ambulans'), findsOneWidget);
        expect(find.text('Rujukan RS Pusat / VIP'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kode Referensi Pasien / No. RM'),
          'RM-2026-0999',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Alamat Tujuan'),
          'RSUP Hasan Sadikin, Bandung',
        );
        await ensureAndTap(find.text('Kirim Permintaan Ambulans'));

        await tester.scrollUntilVisible(
          find.textContaining('RM-2026-0999'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('RM-2026-0999'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // 2. Navigate to Riwayat tab via 'Lihat Semua'
        await tester.scrollUntilVisible(
          find.text('Lihat Semua'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await ensureAndTap(find.text('Lihat Semua'));
        expect(find.text('Riwayat Pesanan'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.byIcon(Icons.add_circle_outline), findsNothing);

        // Open single-row Filter Bottom Sheet -> select Jenazah -> dynamic count
        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Filter Riwayat'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Jenazah'));
        await tester.pumpAndSettle();
        expect(find.text('Tampilkan 1 Pesanan'), findsOneWidget);

        await tester.tap(find.text('Tampilkan 1 Pesanan'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-003'), findsOneWidget);
        expect(find.text('AMB-2026-001'), findsNothing);

        // Reopen Filter Bottom Sheet and Reset
        await tester.tap(find.text('Filter'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();
        expect(find.text('Tampilkan 5 Pesanan'), findsOneWidget);
        await tester.tap(find.text('Tampilkan 5 Pesanan'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-001'), findsOneWidget);

        // Search RM-2026-0381 -> AMB-2026-003 only
        await tester.enterText(
          find.widgetWithText(TextField, 'Cari kode, No. RM, atau tujuan...'),
          'RM-2026-0381',
        );
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-003'), findsOneWidget);
        expect(find.text('AMB-2026-001'), findsNothing);

        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();

        // Filter status Ditolak -> AMB-2026-004
        await ensureAndTap(find.widgetWithText(ChoiceChip, 'Ditolak'));
        expect(find.text('AMB-2026-004'), findsOneWidget);
        expect(find.text('AMB-2026-001'), findsNothing);

        await ensureAndTap(find.widgetWithText(ChoiceChip, 'Semua'));

        // Cancel PENDING request AMB-2026-001
        await tester.scrollUntilVisible(
          find.text('AMB-2026-001'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await ensureAndTap(find.text('AMB-2026-001'));
        await ensureAndTap(find.text('Batalkan Permintaan'));
        expect(find.text('Batalkan Permintaan?'), findsOneWidget);
        await tester.tap(find.text('Ya, Batalkan'));
        await tester.pumpAndSettle();

        expect(find.text('Dibatalkan'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 3. Switch to Pesan tab (no refresh button in AppBar)
        await tester.tap(find.text('Pesan'));
        await tester.pumpAndSettle();
        expect(find.text('Pesan Supir'), findsOneWidget);
        expect(find.byIcon(Icons.refresh), findsNothing);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Aktif'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-002'), findsOneWidget);
        expect(find.text('AMB-2026-003'), findsNothing);

        await ensureAndTap(find.text('AMB-2026-002'));
        expect(find.text('Chat Pesanan'), findsOneWidget);
        expect(find.text('Chat Aktif'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Mohon konfirmasi posisi di gerbang depan.',
        );
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();
        expect(
          find.text('Mohon konfirmasi posisi di gerbang depan.'),
          findsOneWidget,
        );

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.text('Mohon konfirmasi posisi di gerbang depan.'),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(ChoiceChip, 'Arsip'));
        await tester.pumpAndSettle();
        expect(find.text('AMB-2026-003'), findsOneWidget);

        await ensureAndTap(find.text('AMB-2026-003'));
        expect(find.text('Arsip (Read-Only)'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 4. Switch to Profil tab
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Profil Akun'), findsOneWidget);
        expect(find.text('Bangsal Melati'), findsOneWidget);
        expect(
          find.textContaining('dikelola oleh Admin RSUD'),
          findsOneWidget,
        );

        // Change password flow
        await ensureAndTap(find.text('Ubah Kata Sandi'));
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi Saat Ini'),
          '123456',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi Baru'),
          '654321',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi Baru'),
          '654321',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi berhasil diperbarui.'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // Guide & Privacy dialog
        await ensureAndTap(find.text('Panduan Singkat & Privasi Data'));
        expect(find.text('Panduan & Privasi Data'), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Logout with confirmation
        await ensureAndTap(find.text('Keluar dari Akun'));
        expect(find.text('Keluar dari Aplikasi?'), findsOneWidget);
        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk'), findsOneWidget);
      },
    );
  });
}

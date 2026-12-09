import 'package:flutter_test/flutter_test.dart';

import 'package:rsud_ambulance_app/core/config/app_config.dart';
import 'package:rsud_ambulance_app/core/constants/app_enums.dart';
import 'package:rsud_ambulance_app/data/datasources/mock_data_source.dart';
import 'package:rsud_ambulance_app/data/models/ai_dispatch_recommendation.dart';
import 'package:rsud_ambulance_app/data/models/ambulance_request.dart';
import 'package:rsud_ambulance_app/data/models/ambulance_unit.dart';
import 'package:rsud_ambulance_app/data/models/app_user.dart';
import 'package:rsud_ambulance_app/data/models/chat_message.dart';
import 'package:rsud_ambulance_app/data/models/ward.dart';
import 'package:rsud_ambulance_app/data/repositories/auth_repository.dart';
import 'package:rsud_ambulance_app/features/auth/auth_provider.dart';

void main() {
  group('API Enum Serialization', () {
    test('round-trips all 6 enums via apiValue and fromApiValue', () {
      for (final value in UserRole.values) {
        expect(UserRole.fromApiValue(value.apiValue), value);
      }
      expect(UserRole.fromApiValue(' nurse '), UserRole.nurse);
      expect(() => UserRole.fromApiValue('UNKNOWN'), throwsArgumentError);

      for (final value in ServiceCategory.values) {
        expect(ServiceCategory.fromApiValue(value.apiValue), value);
      }
      expect(
        () => ServiceCategory.fromApiValue('INVALID'),
        throwsArgumentError,
      );

      for (final value in AmbulanceVehicleType.values) {
        expect(AmbulanceVehicleType.fromApiValue(value.apiValue), value);
      }
      expect(
        () => AmbulanceVehicleType.fromApiValue('INVALID'),
        throwsArgumentError,
      );

      for (final value in AmbulanceUnitStatus.values) {
        expect(AmbulanceUnitStatus.fromApiValue(value.apiValue), value);
      }
      expect(
        () => AmbulanceUnitStatus.fromApiValue('INVALID'),
        throwsArgumentError,
      );

      for (final value in RequestStatus.values) {
        expect(RequestStatus.fromApiValue(value.apiValue), value);
      }
      expect(
        () => RequestStatus.fromApiValue('INVALID'),
        throwsArgumentError,
      );

      for (final value in AiPriorityLevel.values) {
        expect(AiPriorityLevel.fromApiValue(value.apiValue), value);
      }
      expect(
        () => AiPriorityLevel.fromApiValue('INVALID'),
        throwsArgumentError,
      );
    });
  });

  group('Model JSON Serialization (snake_case contract)', () {
    test('Ward toJson and fromJson round-trip', () {
      const ward = Ward(
        id: 'ward-1',
        name: 'Bangsal Melati',
        floor: 'Lt. 2',
        building: 'Gedung A',
      );
      final json = ward.toJson();
      expect(json, {
        'id': 'ward-1',
        'name': 'Bangsal Melati',
        'floor': 'Lt. 2',
        'building': 'Gedung A',
      });

      final parsed = Ward.fromJson(json);
      expect(parsed.id, ward.id);
      expect(parsed.name, ward.name);
      expect(parsed.floor, ward.floor);
      expect(parsed.building, ward.building);
    });

    test('AppUser toJson and fromJson round-trip', () {
      const user = AppUser(
        id: 'user-nurse-1',
        username: 'perawat_melati',
        fullName: 'Ns. Siti Rahmawati',
        role: UserRole.nurse,
        wardId: 'ward-1',
        isAvailable: true,
        isActive: true,
        todayTripCount: 2,
      );

      final json = user.toJson();
      expect(json['full_name'], 'Ns. Siti Rahmawati');
      expect(json['role'], 'NURSE');
      expect(json['ward_id'], 'ward-1');
      expect(json['is_available'], isTrue);
      expect(json['is_active'], isTrue);
      expect(json['today_trip_count'], 2);

      final parsed = AppUser.fromJson(json);
      expect(parsed.id, user.id);
      expect(parsed.username, user.username);
      expect(parsed.fullName, user.fullName);
      expect(parsed.role, UserRole.nurse);
      expect(parsed.wardId, 'ward-1');
      expect(parsed.todayTripCount, 2);
    });

    test('AmbulanceUnit toJson and fromJson round-trip', () {
      const unit = AmbulanceUnit(
        id: 'unit-3',
        plateNumber: 'B 1903 RSU',
        vehicleType: AmbulanceVehicleType.vipReferral,
        status: AmbulanceUnitStatus.inUse,
      );

      final json = unit.toJson();
      expect(json['plate_number'], 'B 1903 RSU');
      expect(json['vehicle_type'], 'VIP_REFERRAL');
      expect(json['status'], 'IN_USE');

      final parsed = AmbulanceUnit.fromJson(json);
      expect(parsed.id, unit.id);
      expect(parsed.plateNumber, unit.plateNumber);
      expect(parsed.vehicleType, AmbulanceVehicleType.vipReferral);
      expect(parsed.status, AmbulanceUnitStatus.inUse);
    });

    test('AiDispatchRecommendation toJson and fromJson round-trip', () {
      const rec = AiDispatchRecommendation(
        priorityLevel: AiPriorityLevel.high,
        recommendedVehicleType: AmbulanceVehicleType.vipReferral,
        recommendedDriverId: 'user-driver-1',
        recommendedUnitId: 'unit-3',
        reason: 'Rujukan VIP prioritas tinggi.',
      );

      final json = rec.toJson();
      expect(json['priority_level'], 'HIGH');
      expect(json['recommended_vehicle_type'], 'VIP_REFERRAL');
      expect(json['recommended_driver_id'], 'user-driver-1');
      expect(json['recommended_unit_id'], 'unit-3');

      final parsed = AiDispatchRecommendation.fromJson(json);
      expect(parsed.priorityLevel, AiPriorityLevel.high);
      expect(parsed.recommendedVehicleType, AmbulanceVehicleType.vipReferral);
      expect(parsed.recommendedDriverId, 'user-driver-1');
      expect(parsed.recommendedUnitId, 'unit-3');
      expect(parsed.reason, rec.reason);
    });

    test('AmbulanceRequest toJson and fromJson round-trip', () {
      final createdAt = DateTime.utc(2026, 12, 9, 10, 0);
      final assignedAt = DateTime.utc(2026, 12, 9, 10, 15);
      final request = AmbulanceRequest(
        id: 'req-10',
        requestCode: 'AMB-2026-010',
        wardId: 'ward-1',
        nurseId: 'user-nurse-1',
        adminId: 'user-admin-1',
        driverId: 'user-driver-1',
        unitId: 'unit-3',
        serviceCategory: ServiceCategory.vipReferral,
        patientRefCode: 'RM-2026-0991',
        destinationAddress: 'RSUPN Dr. Cipto Mangunkusumo',
        mapsReferUrl: 'https://maps.google.com/?q=RSCM',
        notes: 'Butuh oksigen portabel.',
        aiRecommendation: const AiDispatchRecommendation(
          priorityLevel: AiPriorityLevel.high,
          recommendedVehicleType: AmbulanceVehicleType.vipReferral,
          recommendedDriverId: 'user-driver-1',
          recommendedUnitId: 'unit-3',
          reason: 'Prioritas tinggi.',
        ),
        status: RequestStatus.onPickup,
        createdAt: createdAt,
        assignedAt: assignedAt,
      );

      final json = request.toJson();
      expect(json['request_code'], 'AMB-2026-010');
      expect(json['ward_id'], 'ward-1');
      expect(json['nurse_id'], 'user-nurse-1');
      expect(json['service_category'], 'VIP_REFERRAL');
      expect(json['patient_ref_code'], 'RM-2026-0991');
      expect(json['destination_address'], 'RSUPN Dr. Cipto Mangunkusumo');
      expect(json['maps_refer_url'], 'https://maps.google.com/?q=RSCM');
      expect(json['status'], 'ON_PICKUP');
      expect(json['ai_recommendation'], isA<Map<String, dynamic>>());
      expect(json['created_at'], '2026-12-09T10:00:00.000Z');
      expect(json['assigned_at'], '2026-12-09T10:15:00.000Z');
      expect(json['completed_at'], isNull);

      final parsed = AmbulanceRequest.fromJson(json);
      expect(parsed.id, request.id);
      expect(parsed.requestCode, request.requestCode);
      expect(parsed.serviceCategory, ServiceCategory.vipReferral);
      expect(parsed.status, RequestStatus.onPickup);
      expect(parsed.aiRecommendation?.priorityLevel, AiPriorityLevel.high);
      expect(parsed.createdAt.toUtc(), createdAt);
      expect(parsed.assignedAt?.toUtc(), assignedAt);
      expect(parsed.completedAt, isNull);
    });

    test('ChatMessage toJson and fromJson round-trip', () {
      final sentAt = DateTime.utc(2026, 12, 9, 11, 20);
      final message = ChatMessage(
        id: 'msg-99',
        requestId: 'req-2',
        senderId: 'user-driver-1',
        senderName: 'Budi Santoso',
        messageText: 'Sudah tiba di lobi Gedung A.',
        sentAt: sentAt,
      );

      final json = message.toJson();
      expect(json['request_id'], 'req-2');
      expect(json['sender_id'], 'user-driver-1');
      expect(json['sender_name'], 'Budi Santoso');
      expect(json['message_text'], 'Sudah tiba di lobi Gedung A.');
      expect(json['sent_at'], '2026-12-09T11:20:00.000Z');

      final parsed = ChatMessage.fromJson(json);
      expect(parsed.id, message.id);
      expect(parsed.requestId, message.requestId);
      expect(parsed.senderId, message.senderId);
      expect(parsed.senderName, message.senderName);
      expect(parsed.messageText, message.messageText);
      expect(parsed.sentAt.toUtc(), sentAt);
    });
  });

  group('AppConfig', () {
    test('defaults to mock mode and validates supabase configuration', () {
      const mockConfig = AppConfig.mock();
      expect(mockConfig.backendMode, BackendMode.mock);
      expect(mockConfig.isSupabaseConfigured, isFalse);
      expect(mockConfig.modeLabel, 'Mock Lokal (Offline)');

      const completeSupabase = AppConfig(
        backendMode: BackendMode.supabase,
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'anon-key-123',
      );
      expect(completeSupabase.isSupabaseConfigured, isTrue);
      expect(completeSupabase.modeLabel, 'Cloud Demo (Supabase)');

      const missingKeySupabase = AppConfig(
        backendMode: BackendMode.supabase,
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: '   ',
      );
      expect(missingKeySupabase.isSupabaseConfigured, isFalse);
      expect(missingKeySupabase.modeLabel, 'Mock Lokal (Offline)');
    });
  });

  group('MockAuthRepository and Async AuthProvider', () {
    test('login, ward lookup, refreshCurrentUser, and logout work asynchronously', () async {
      final dataSource = MockDataSource();
      final authRepository = MockAuthRepository(dataSource: dataSource);
      final auth = AuthProvider(authRepository: authRepository);

      expect(auth.isAuthenticated, isFalse);
      expect(
        await auth.login(username: 'perawat_melati', password: 'wrong'),
        isFalse,
      );
      expect(auth.errorMessage, isNotNull);

      expect(
        await auth.login(username: 'supir_budi', password: '123456'),
        isTrue,
      );
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.id, 'user-driver-1');
      expect(auth.currentWard, isNull);

      final idx = dataSource.users.indexWhere((u) => u.id == 'user-driver-1');
      dataSource.users[idx] = dataSource.users[idx].copyWith(isAvailable: false);
      await auth.refreshCurrentUser();
      expect(auth.currentUser?.isAvailable, isFalse);

      auth.logout();
      expect(auth.isAuthenticated, isFalse);
      expect(auth.currentUser, isNull);

      expect(
        await auth.login(username: 'perawat_melati', password: '123456'),
        isTrue,
      );
      expect(auth.currentWard?.name, 'Bangsal Melati');
    });
  });
}

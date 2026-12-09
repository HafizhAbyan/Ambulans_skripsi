import 'dart:async';

import 'package:supabase/supabase.dart';

import '../models/ambulance_unit.dart';
import '../models/app_user.dart';
import '../models/ward.dart';

/// Remote Supabase data source with in-memory master cache and Realtime change stream.
class SupabaseDataSource {
  SupabaseDataSource({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) : client = SupabaseClient(supabaseUrl, supabaseAnonKey);

  SupabaseDataSource.withClient(this.client);

  static const String userPublicColumns =
      'id, username, full_name, role, ward_id, is_available, is_active, today_trip_count';

  final SupabaseClient client;

  final Map<String, Ward> _wardsById = {};
  final Map<String, AppUser> _usersById = {};
  final Map<String, AmbulanceUnit> _unitsById = {};

  final StreamController<String> _tableChangesController =
      StreamController<String>.broadcast();
  final Set<String> _pendingTables = <String>{};
  Timer? _debounceTimer;
  RealtimeChannel? _realtimeChannel;

  Stream<String> get tableChanges => _tableChangesController.stream;

  List<AppUser> get cachedUsers => _usersById.values.toList(growable: false);

  List<AmbulanceUnit> get cachedUnits =>
      _unitsById.values.toList(growable: false);

  Future<void> syncMasterCache() async {
    final results = await Future.wait([
      client.from('wards').select(),
      client.from('users').select(userPublicColumns),
      client.from('ambulance_units').select(),
    ]);

    final wards = (results[0] as List<dynamic>)
        .map((row) => Ward.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
    final users = (results[1] as List<dynamic>)
        .map((row) => AppUser.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
    final units = (results[2] as List<dynamic>)
        .map(
          (row) =>
              AmbulanceUnit.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);

    cacheWards(wards);
    cacheUsers(users);
    cacheUnits(units);
  }

  Future<void> ensureMasterCacheLoaded() async {
    if (_wardsById.isEmpty || _usersById.isEmpty || _unitsById.isEmpty) {
      await syncMasterCache();
    }
  }

  void cacheWards(Iterable<Ward> wards) {
    _wardsById
      ..clear()
      ..addEntries(wards.map((ward) => MapEntry(ward.id, ward)));
  }

  void cacheUsers(Iterable<AppUser> users) {
    _usersById
      ..clear()
      ..addEntries(users.map((user) => MapEntry(user.id, user)));
  }

  void cacheUnits(Iterable<AmbulanceUnit> units) {
    _unitsById
      ..clear()
      ..addEntries(units.map((unit) => MapEntry(unit.id, unit)));
  }

  void upsertWard(Ward ward) {
    _wardsById[ward.id] = ward;
  }

  void upsertUser(AppUser user) {
    _usersById[user.id] = user;
  }

  void upsertUnit(AmbulanceUnit unit) {
    _unitsById[unit.id] = unit;
  }

  void removeWard(String wardId) {
    _wardsById.remove(wardId);
  }

  void removeUser(String userId) {
    _usersById.remove(userId);
  }

  void removeUnit(String unitId) {
    _unitsById.remove(unitId);
  }

  Ward? findWardById(String? wardId) {
    if (wardId == null) return null;
    return _wardsById[wardId];
  }

  AppUser? findUserById(String? userId) {
    if (userId == null) return null;
    return _usersById[userId];
  }

  AmbulanceUnit? findUnitById(String? unitId) {
    if (unitId == null) return null;
    return _unitsById[unitId];
  }

  Future<void> resetDemoData() async {
    await client.rpc<dynamic>('reset_demo_data');
    await syncMasterCache();
  }

  void startRealtime() {
    if (_realtimeChannel != null) return;
    _realtimeChannel = client
        .channel('rsud-demo-sync')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          callback: (payload) => _scheduleEmit(payload.table),
        )
        .subscribe();
  }

  void _scheduleEmit(String table) {
    if (_tableChangesController.isClosed) return;
    _pendingTables.add(table);
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (_tableChangesController.isClosed) return;
      final tables = _pendingTables.toList(growable: false);
      _pendingTables.clear();
      for (final changedTable in tables) {
        _tableChangesController.add(changedTable);
      }
    });
  }

  Future<void> dispose() async {
    _debounceTimer?.cancel();
    _pendingTables.clear();
    if (_realtimeChannel != null) {
      await client.removeChannel(_realtimeChannel!);
      _realtimeChannel = null;
    }
    await _tableChangesController.close();
    await client.dispose();
  }
}

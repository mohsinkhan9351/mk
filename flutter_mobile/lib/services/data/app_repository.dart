import "dart:async";
import "dart:convert";

import "package:connectivity_plus/connectivity_plus.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "../../models/app_models.dart";
import "../notifications/notification_service.dart";
import "../storage/local_health_db.dart";
import "../supabase/supabase_service.dart";

class AppRepository {
  AppRepository._();

  static final AppRepository instance = AppRepository._();

  static const String _lastSyncKey = "sync_last_ms";
  static const String _offlineLoginKey = "offline_logged_in";
  static const String _notificationsKey = "settings_notifications";
  static const String _languageKey = "settings_language";
  static const String _darkModeKey = "settings_dark_mode";
  static const String _supabaseBackfillKey = "supabase_backfill_done";

  final LocalHealthDb _db = LocalHealthDb.instance;
  final SupabaseService _supabase = SupabaseService.instance;
  final Connectivity _connectivity = Connectivity();

  SharedPreferences? _prefs;
  Timer? _syncTimer;
  SupabaseAuthSession? _authSession;
  Future<void>? _syncInFlight;
  bool _syncRequested = false;
  bool _passwordRecoveryActive = false;
  StreamSubscription<AuthState>? _authStateSubscription;
  final StreamController<bool> _passwordRecoveryController =
      StreamController<bool>.broadcast();

  Stream<bool> get passwordRecoveryChanges =>
      _passwordRecoveryController.stream;
  bool get isPasswordRecovery => _passwordRecoveryActive;

  String _currentLocalUserId() {
    final uid = userId;
    if (uid != null && uid.trim().isNotEmpty) {
      return uid.trim();
    }
    final offline = _prefs?.getBool(_offlineLoginKey) ?? false;
    return offline ? "offline_local_user" : "anonymous_local_user";
  }

  Future<void> _refreshDbUserScope() async {
    await _db.setActiveUser(_currentLocalUserId());
  }

  Future<void> _beginAuthenticatedSession(SupabaseAuthSession session) async {
    _authSession = session;
    await setOfflineLogin(false);
    _setPasswordRecoveryActive(false);
    await _pullSupabaseProfile(seedFromSession: true);
  }

  void _setPasswordRecoveryActive(bool value) {
    if (_passwordRecoveryActive == value) return;
    _passwordRecoveryActive = value;
    _passwordRecoveryController.add(value);
  }

  void _scheduleSync() {
    unawaited(syncNow());
  }

  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _db.initialize();
    await _supabase.initialize();
    _authStateSubscription ??= _supabase.authStateChanges.listen(
      (state) {
        final event = state.event;
        if (event == AuthChangeEvent.passwordRecovery) {
          _authSession = _supabase.currentSession;
          unawaited(setOfflineLogin(false));
          _setPasswordRecoveryActive(true);
          return;
        }
        if (event == AuthChangeEvent.signedOut) {
          _authSession = null;
          _setPasswordRecoveryActive(false);
          return;
        }
        if (event == AuthChangeEvent.signedIn ||
            event == AuthChangeEvent.userUpdated ||
            event == AuthChangeEvent.tokenRefreshed ||
            event == AuthChangeEvent.initialSession ||
            event == AuthChangeEvent.mfaChallengeVerified) {
          _authSession = _supabase.currentSession;
        }
      },
    );
    _authSession = await _supabase.restoreSession();
    await _refreshDbUserScope();
    await _purgeLegacyMockSeedDataIfPresent();
    try {
      await NotificationService.instance.initialize();
    } catch (_) {
      // Local notifications unavailable on this platform/device state.
    }

    _connectivity.onConnectivityChanged.listen((results) {
      if (results.isEmpty ||
          results.every((value) => value == ConnectivityResult.none)) {
        return;
      }
      _scheduleSync();
    });

    _syncTimer ??= Timer.periodic(
      const Duration(minutes: 5),
      (_) => _scheduleSync(),
    );

    await _pullSupabaseProfile();
  }

  bool get isLoggedIn {
    if (_authSession != null) return true;
    if (_supabase.isAvailable && _supabase.currentSession != null) return true;
    final offline = _prefs?.getBool(_offlineLoginKey) ?? false;
    return offline;
  }

  String? get userId =>
      _authSession?.userId ??
      (_supabase.isAvailable ? _supabase.auth.currentUser?.id : null);
  SupabaseAuthSession? get authSession =>
      _authSession ?? _supabase.currentSession;

  Future<void> setOfflineLogin(bool value) async {
    await _prefs?.setBool(_offlineLoginKey, value);
    await _refreshDbUserScope();
  }

  String get selectedLanguageCode =>
      _prefs?.getString(_languageKey) ?? "english";

  Future<void> setSelectedLanguage(String code) async {
    await _prefs?.setString(_languageKey, code);
  }

  bool get isDarkModeEnabled => _prefs?.getBool(_darkModeKey) ?? false;

  Future<void> setDarkModeEnabled(bool enabled) async {
    await _prefs?.setBool(_darkModeKey, enabled);
  }

  Future<SupabaseAuthSession> signInWithSupabaseGoogle() async {
    final session = await _supabase.signInWithGoogle();
    await _beginAuthenticatedSession(session);
    return session;
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final session = await _supabase.signInWithEmail(
      email: email,
      password: password,
    );
    await _beginAuthenticatedSession(session);
  }

  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final session = await _supabase.signUpWithEmail(
      name: name,
      email: email,
      password: password,
    );
    if (session == null) {
      return false;
    }
    await _beginAuthenticatedSession(session);
    return true;
  }

  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    await _supabase.sendPasswordResetEmail(email: email);
  }

  Future<void> updatePassword({
    required String newPassword,
  }) async {
    final session = await _supabase.updatePassword(newPassword: newPassword);
    if (session != null) {
      _authSession = session;
      await setOfflineLogin(false);
      await _pullSupabaseProfile(seedFromSession: true);
    }
  }

  void finishPasswordRecovery() {
    _setPasswordRecoveryActive(false);
  }

  Future<void> cancelPasswordRecovery() async {
    await _supabase.signOut();
    _authSession = null;
    await setOfflineLogin(false);
    _setPasswordRecoveryActive(false);
  }

  Future<String> requestPhoneOtp(String phone) async {
    if (phone.trim().isEmpty) {
      throw StateError("Phone number is required.");
    }
    throw StateError(
        "Phone OTP login is not available in the Supabase-only build.");
  }

  Future<void> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    if (verificationId.trim().isEmpty || smsCode.trim().isEmpty) {
      throw StateError("Verification ID and SMS code are required.");
    }
    throw StateError(
        "Phone OTP login is not available in the Supabase-only build.");
  }

  Future<void> signOut() async {
    await _supabase.signOut();
    _authSession = null;
    await setOfflineLogin(false);
    _setPasswordRecoveryActive(false);
  }

  Future<void> _purgeLegacyMockSeedDataIfPresent() async {
    final rows = await _db.getCachedCattleRows(includeDeleted: true);
    if (rows.isEmpty) return;

    final mockIds = <String>{"1", "2", "3", "4"};
    final mockMuzzles = <String>{
      "MZL-99.7-001",
      "MZL-88.3-002",
      "MZL-91.2-003",
      "MZL-76.5-004",
    };
    final looksLikeLegacySeed = rows.length == 4 &&
        rows.every((row) => mockIds.contains(row.cattle.id)) &&
        rows.every((row) => mockMuzzles.contains(row.cattle.muzzleId));
    if (!looksLikeLegacySeed) return;

    await _db.clearCachedCattle();
    await _db.clearCachedAlerts();
  }

  Future<void> saveDeviceToken() async {
    // FCM token sync is disabled in the Supabase-only build.
  }

  Future<List<Cattle>> getLocalCattle() async {
    final rows = await _db.getCachedCattleRows();
    return rows.map((row) => row.cattle).toList();
  }

  Future<List<FarmAlert>> getLocalAlerts() async {
    final rows = await _db.getCachedAlertRows();
    return rows.map((row) => row.alert).toList();
  }

  Future<UserProfile?> getLocalProfile() async {
    final row = await _db.getCachedProfileRow();
    return row?.user;
  }

  Future<void> seedIfEmpty({
    required List<Cattle> cattle,
    required List<FarmAlert> alerts,
    required UserProfile user,
  }) async {
    final existingCattle = await _db.getCachedCattleRows();
    final existingAlerts = await _db.getCachedAlertRows();
    final existingUser = await _db.getCachedProfileRow();

    if (existingCattle.isEmpty) {
      for (final c in cattle) {
        await _db.upsertCachedCattle(c);
      }
    }
    if (existingAlerts.isEmpty) {
      for (final a in alerts) {
        await _db.upsertCachedAlert(a);
      }
    }
    if (existingUser == null) {
      await _db.upsertCachedUser(user);
    }
  }

  Future<void> upsertCattle(Cattle cattle) async {
    await _db.upsertCachedCattle(cattle);
    await _db.enqueueSync(
      entityType: "cattle",
      action: "upsert",
      payload: _cattleToMap(cattle),
    );
    _scheduleSync();
  }

  Future<void> deleteCattle(String id) async {
    await _db.markCattleDeleted(id);
    await _db.enqueueSync(
      entityType: "cattle",
      action: "delete",
      payload: <String, dynamic>{"id": id},
    );
    _scheduleSync();
  }

  Future<void> deleteCowDataByMuzzleId(String muzzleId) async {
    final cowId = muzzleId.trim();
    if (cowId.isEmpty) return;
    await _db.deleteCowAndHealthLogs(cowId);
    _scheduleSync();
  }

  Future<void> upsertAlert(FarmAlert alert) async {
    await _db.upsertCachedAlert(alert);
    final notificationsEnabled = _prefs?.getBool(_notificationsKey) ?? true;
    if (notificationsEnabled && !alert.read) {
      await NotificationService.instance.showAlertNotification(
        title: alert.title,
        body: alert.description,
      );
    }
    await _db.enqueueSync(
      entityType: "alerts",
      action: "upsert",
      payload: _alertToMap(alert),
    );
    _scheduleSync();
  }

  Future<void> markAlertRead(String id, bool read) async {
    final alerts = await _db.getCachedAlertRows(includeDeleted: true);
    final match = alerts.where((a) => a.alert.id == id).firstOrNull;
    if (match == null) return;
    final updated = match.alert.copyWith(read: read);
    await _db.upsertCachedAlert(updated,
        updatedAt: DateTime.now().millisecondsSinceEpoch);
    await _db.enqueueSync(
      entityType: "alerts",
      action: "read",
      payload: <String, dynamic>{"id": id, "read": read},
    );
    _scheduleSync();
  }

  Future<void> deleteAlert(String id) async {
    await _db.markAlertDeleted(id);
    await _db.enqueueSync(
      entityType: "alerts",
      action: "delete",
      payload: <String, dynamic>{"id": id},
    );
    _scheduleSync();
  }

  Future<void> upsertProfile(UserProfile profile) async {
    await _db.upsertCachedUser(profile);
    await _upsertSupabaseProfile(profile);
    await _db.enqueueSync(
      entityType: "profile",
      action: "upsert",
      payload: _profileToMap(profile),
    );
    _scheduleSync();
  }

  String _syncKeyFor(String uid) => "${_lastSyncKey}_$uid";

  Future<void> syncNow() async {
    _syncRequested = true;
    final inFlight = _syncInFlight;
    if (inFlight != null) {
      return inFlight;
    }

    final completer = Completer<void>();
    _syncInFlight = completer.future;
    unawaited(() async {
      try {
        while (_syncRequested) {
          _syncRequested = false;
          await _runSyncNow();
        }
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } finally {
        _syncInFlight = null;
      }
    }());
    return completer.future;
  }

  Future<void> _runSyncNow() async {
    final uid = userId;
    if (uid == null) return;

    if (!await _hasNetworkConnection()) return;

    final canUseSupabase = _supabase.isAvailable &&
        (_authSession != null || _supabase.currentSession != null);
    // Database sync is Supabase-only. Firebase is not used for DB sync.
    if (!canUseSupabase) return;

    await _backfillSupabaseIfNeeded(uid);
    await _flushQueue(uid);
    await _pullRemoteUpdatesFromSupabase(uid);
    await _prefs?.setInt(
        _syncKeyFor(uid), DateTime.now().millisecondsSinceEpoch);
  }

  Future<bool> _hasNetworkConnection() async {
    final connectivity = await _connectivity.checkConnectivity();
    if (connectivity.isEmpty) return false;
    return connectivity.any((value) => value != ConnectivityResult.none);
  }

  Future<void> _flushQueue(String uid) async {
    final queue = await _db.getSyncQueue();
    for (final item in queue) {
      try {
        await _applyQueueItemToSupabase(uid, item);
        await _db.deleteSyncQueueItem(item.id);
      } catch (_) {
        break;
      }
    }
  }

  Future<void> _applyQueueItemToSupabase(String uid, SyncQueueItem item) async {
    if (item.entityType == "cattle") {
      final id = item.payload["id"]?.toString() ?? "";
      if (id.isEmpty) return;

      final payload = <String, dynamic>{
        "name": item.payload["name"],
        "breed": item.payload["breed"],
        "age": _readInt(item.payload["age"]),
        "muzzle_id": item.payload["muzzleId"] ?? item.payload["muzzle_id"],
        "health_score": _readInt(
            item.payload["healthScore"] ?? item.payload["health_score"]),
        "status": item.payload["status"],
        "location": item.payload["location"],
        "last_scan": item.payload["lastScan"] ?? item.payload["last_scan"],
        "digital_twin_active": _readBool(item.payload["digitalTwinActive"] ??
            item.payload["digital_twin_active"]),
        "alerts": _readInt(item.payload["alerts"]),
        "deleted": false,
      };

      if (item.action == "delete") {
        payload["deleted"] = true;
      }

      await _supabase.upsertUserCattle(
        userId: uid,
        cattleId: id,
        payload: payload,
      );
      return;
    }

    if (item.entityType == "alerts") {
      final id = item.payload["id"]?.toString() ?? "";
      if (id.isEmpty) return;

      final payload = <String, dynamic>{
        "cattle_id": item.payload["cattleId"] ?? item.payload["cattle_id"],
        "cattle_name":
            item.payload["cattleName"] ?? item.payload["cattle_name"],
        "cattle_breed":
            item.payload["cattleBreed"] ?? item.payload["cattle_breed"],
        "type": item.payload["type"],
        "title": item.payload["title"],
        "description": item.payload["description"],
        "time": item.payload["time"],
        "read": _readBool(item.payload["read"]),
        "action_required": _readBool(
            item.payload["actionRequired"] ?? item.payload["action_required"]),
        "deleted": false,
      };

      if (item.action == "delete") {
        payload["deleted"] = true;
      } else if (item.action == "read") {
        payload["read"] = _readBool(item.payload["read"] ?? true);
      }

      await _supabase.upsertUserAlert(
        userId: uid,
        alertId: id,
        payload: payload,
      );
      return;
    }

    if (item.entityType == "profile") {
      await _supabase.upsertProfile(
        userId: uid,
        profile: <String, dynamic>{
          "name": (item.payload["name"] ?? "").toString(),
          "role": (item.payload["role"] ?? "").toString(),
          "phone": (item.payload["phone"] ?? "").toString(),
          "location": (item.payload["location"] ?? "").toString(),
          "email": (item.payload["email"] ?? "").toString(),
          "membership": (item.payload["membership"] ?? "").toString(),
          "total_cattle": _readInt(item.payload["totalCattle"]),
          "total_scans": _readInt(item.payload["totalScans"]),
          "total_alerts": _readInt(item.payload["totalAlerts"]),
        },
      );
      return;
    }

    if (item.entityType == "cow_records") {
      final id = item.payload["id"]?.toString() ?? "";
      if (id.isEmpty) return;
      final payload = <String, dynamic>{
        "name": (item.payload["name"] ?? "").toString(),
        "breed": (item.payload["breed"] ?? "").toString(),
        "age": _readInt(item.payload["age"]),
        "location": (item.payload["location"] ?? "").toString(),
        "embedding_vector": _readDoubleList(
          item.payload["embeddingVector"] ?? item.payload["embedding_vector"],
        ),
        "deleted": item.action == "delete",
      };
      await _supabase.upsertUserCowRecord(
        userId: uid,
        cowId: id,
        payload: payload,
      );
      return;
    }

    if (item.entityType == "health_logs") {
      final id = item.payload["id"]?.toString() ?? "";
      if (id.isEmpty) return;
      final payload = <String, dynamic>{
        "cow_id":
            (item.payload["cowId"] ?? item.payload["cow_id"] ?? "").toString(),
        "acoustic_result": _readJsonMap(
          item.payload["acousticResult"] ?? item.payload["acoustic_result"],
        ),
        "skin_result": _readJsonMap(
            item.payload["skinResult"] ?? item.payload["skin_result"]),
        "risk_score": _readDouble(
            item.payload["riskScore"] ?? item.payload["risk_score"]),
        "risk_level":
            (item.payload["riskLevel"] ?? item.payload["risk_level"] ?? "")
                .toString(),
        "health_status": (item.payload["healthStatus"] ??
                item.payload["health_status"] ??
                "")
            .toString(),
        "recommendations": (item.payload["recommendations"] ?? "").toString(),
        "timestamp_ms":
            _readInt(item.payload["timestamp"] ?? item.payload["timestamp_ms"]),
        "deleted": item.action == "delete",
      };
      await _supabase.upsertUserHealthLog(
        userId: uid,
        logId: id,
        payload: payload,
      );
      return;
    }

    if (item.entityType == "assistant_messages") {
      final id = item.payload["id"]?.toString() ?? "";
      if (id.isEmpty) return;
      final payload = <String, dynamic>{
        "role": (item.payload["role"] ?? "").toString(),
        "text": (item.payload["text"] ?? "").toString(),
        "source": (item.payload["source"] ?? "").toString(),
        "timestamp_ms":
            _readInt(item.payload["timestamp"] ?? item.payload["timestamp_ms"]),
        "deleted": item.action == "delete",
      };
      await _supabase.upsertUserAssistantMessage(
        userId: uid,
        messageId: id,
        payload: payload,
      );
    }
  }

  Future<void> _pullRemoteUpdatesFromSupabase(String uid) async {
    final lastSync = _prefs?.getInt(_syncKeyFor(uid)) ?? 0;

    final cattleRows = await _supabase.fetchUserCattle(
      userId: uid,
      updatedAfterMs: lastSync,
    );
    await _mergeSupabaseCattle(cattleRows);

    final alertRows = await _supabase.fetchUserAlerts(
      userId: uid,
      updatedAfterMs: lastSync,
    );
    await _mergeSupabaseAlerts(alertRows);

    final cowRows = await _supabase.fetchUserCowRecords(
      userId: uid,
      updatedAfterMs: lastSync,
    );
    await _mergeSupabaseCowRecords(cowRows);

    final healthRows = await _supabase.fetchUserHealthLogs(
      userId: uid,
      updatedAfterMs: lastSync,
    );
    await _mergeSupabaseHealthLogs(healthRows);

    final assistantRows = await _supabase.fetchUserAssistantMessages(
      userId: uid,
      updatedAfterMs: lastSync,
    );
    await _mergeSupabaseAssistantMessages(assistantRows);

    final profile = await _supabase.fetchProfile(userId: uid);
    if (profile != null) {
      await _mergeSupabaseProfile(profile);
    }
  }

  Future<void> _mergeSupabaseCattle(List<Map<String, dynamic>> rows) async {
    final localRows = await _db.getCachedCattleRows(includeDeleted: true);
    final localById = {
      for (final row in localRows) row.cattle.id: row,
    };

    for (final data in rows) {
      final id = (data["id"] ?? "").toString();
      if (id.isEmpty) continue;

      final updatedAt =
          _readTimestampMs(data["updated_at"] ?? data["updatedAt"]);
      final local = localById[id];
      if (local != null && local.updatedAt >= updatedAt) {
        continue;
      }

      final deleted = _readBool(data["deleted"]);
      if (deleted) {
        await _db.markCattleDeleted(id);
        continue;
      }

      final cattle = Cattle(
        id: id,
        name: (data["name"] ?? "").toString(),
        breed: (data["breed"] ?? "").toString(),
        age: _readInt(data["age"]),
        muzzleId: (data["muzzleId"] ?? data["muzzle_id"] ?? "").toString(),
        healthScore: _readInt(data["healthScore"] ?? data["health_score"]),
        status: (data["status"] ?? "healthy").toString(),
        location: (data["location"] ?? "").toString(),
        lastScan: (data["lastScan"] ?? data["last_scan"] ?? "").toString(),
        digitalTwinActive: _readBool(
          data["digitalTwinActive"] ?? data["digital_twin_active"],
        ),
        alerts: _readInt(data["alerts"]),
      );
      await _db.upsertCachedCattle(cattle, updatedAt: updatedAt);
    }
  }

  Future<void> _mergeSupabaseAlerts(List<Map<String, dynamic>> rows) async {
    final localRows = await _db.getCachedAlertRows(includeDeleted: true);
    final localById = {
      for (final row in localRows) row.alert.id: row,
    };

    for (final data in rows) {
      final id = (data["id"] ?? "").toString();
      if (id.isEmpty) continue;

      final updatedAt =
          _readTimestampMs(data["updated_at"] ?? data["updatedAt"]);
      final local = localById[id];
      if (local != null && local.updatedAt >= updatedAt) {
        continue;
      }

      final deleted = _readBool(data["deleted"]);
      if (deleted) {
        await _db.markAlertDeleted(id);
        continue;
      }

      final alert = FarmAlert(
        id: id,
        cattleId: (data["cattleId"] ?? data["cattle_id"] ?? "").toString(),
        cattleName:
            (data["cattleName"] ?? data["cattle_name"] ?? "").toString(),
        cattleBreed:
            (data["cattleBreed"] ?? data["cattle_breed"] ?? "").toString(),
        type: (data["type"] ?? "warning").toString(),
        title: (data["title"] ?? "").toString(),
        description: (data["description"] ?? "").toString(),
        time: (data["time"] ?? "").toString(),
        read: _readBool(data["read"]),
        actionRequired:
            _readBool(data["actionRequired"] ?? data["action_required"]),
      );
      await _db.upsertCachedAlert(alert, updatedAt: updatedAt);

      final notificationsEnabled = _prefs?.getBool(_notificationsKey) ?? true;
      if (notificationsEnabled && !alert.read) {
        await NotificationService.instance.showAlertNotification(
          title: alert.title,
          body: alert.description,
        );
      }
    }
  }

  Future<void> _mergeSupabaseCowRecords(List<Map<String, dynamic>> rows) async {
    final localRows = await _db.getCowRows(includeDeleted: true);
    final localById = {for (final row in localRows) row.cow.cowId: row};

    for (final data in rows) {
      final id = (data["id"] ?? "").toString();
      if (id.isEmpty) continue;
      final updatedAt =
          _readTimestampMs(data["updated_at"] ?? data["updatedAt"]);
      final local = localById[id];
      if (local != null && local.updatedAt >= updatedAt) continue;

      final deleted = _readBool(data["deleted"]);
      if (deleted) {
        await _db.markCowDeleted(
          id,
          enqueueSync: false,
          updatedAt: updatedAt,
        );
        continue;
      }

      final cow = CowRecord(
        cowId: id,
        name: (data["name"] ?? "").toString(),
        breed: (data["breed"] ?? "").toString(),
        age: _readInt(data["age"]),
        location: (data["location"] ?? "").toString(),
        embeddingVector: _readDoubleList(
          data["embedding_vector"] ?? data["embeddingVector"],
        ),
      );
      await _db.upsertCow(
        cow,
        updatedAt: updatedAt,
        enqueueSync: false,
      );
    }
  }

  Future<void> _mergeSupabaseHealthLogs(List<Map<String, dynamic>> rows) async {
    final localRows = await _db.getHealthLogs(includeDeleted: true);
    final localById = {for (final row in localRows) row.remoteId: row};

    for (final data in rows) {
      final id = (data["id"] ?? "").toString();
      if (id.isEmpty) continue;
      final updatedAt =
          _readTimestampMs(data["updated_at"] ?? data["updatedAt"]);
      final local = localById[id];
      if (local != null && local.updatedAt >= updatedAt) continue;

      final deleted = _readBool(data["deleted"]);
      if (deleted) {
        await _db.markHealthLogDeleted(
          id,
          enqueueSync: false,
          updatedAt: updatedAt,
        );
        continue;
      }

      await _db.insertHealthLog(
        cowId: (data["cow_id"] ?? data["cowId"] ?? "").toString(),
        acousticResult:
            _readJsonMap(data["acoustic_result"] ?? data["acousticResult"]),
        skinResult: _readJsonMap(data["skin_result"] ?? data["skinResult"]),
        riskScore: _readDouble(data["risk_score"] ?? data["riskScore"]),
        riskLevel: (data["risk_level"] ?? data["riskLevel"] ?? "").toString(),
        healthStatus:
            (data["health_status"] ?? data["healthStatus"] ?? "").toString(),
        recommendations: (data["recommendations"] ?? "").toString(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          _readInt(data["timestamp_ms"] ?? data["timestamp"]),
        ),
        remoteId: id,
        updatedAt: updatedAt,
        deleted: false,
        enqueueSync: false,
      );
    }
  }

  Future<void> _mergeSupabaseAssistantMessages(
      List<Map<String, dynamic>> rows) async {
    final localRows = await _db.getAssistantMessages(includeDeleted: true);
    final localById = {for (final row in localRows) row.remoteId: row};

    for (final data in rows) {
      final id = (data["id"] ?? "").toString();
      if (id.isEmpty) continue;
      final updatedAt =
          _readTimestampMs(data["updated_at"] ?? data["updatedAt"]);
      final local = localById[id];
      if (local != null && local.updatedAt >= updatedAt) continue;

      final deleted = _readBool(data["deleted"]);
      if (deleted) {
        await _db.markAssistantMessageDeleted(
          id,
          enqueueSync: false,
          updatedAt: updatedAt,
        );
        continue;
      }

      await _db.insertAssistantMessage(
        role: (data["role"] ?? "").toString(),
        text: (data["text"] ?? "").toString(),
        source: (data["source"] ?? "").toString(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          _readInt(data["timestamp_ms"] ?? data["timestamp"]),
        ),
        remoteId: id,
        updatedAt: updatedAt,
        deleted: false,
        enqueueSync: false,
      );
    }
  }

  Future<void> _mergeSupabaseProfile(Map<String, dynamic> data) async {
    final updatedAt = _readTimestampMs(data["updated_at"] ?? data["updatedAt"]);
    final local = await _db.getCachedProfileRow();
    if (local != null && local.updatedAt >= updatedAt) return;

    final profile = _profileFromSupabaseMap(data);
    await _db.upsertCachedUser(profile, updatedAt: updatedAt);
  }

  String _supabaseBackfillKeyFor(String uid) => "${_supabaseBackfillKey}_$uid";

  Future<void> _backfillSupabaseIfNeeded(String uid) async {
    final backfillDone = _prefs?.getBool(_supabaseBackfillKeyFor(uid)) ?? false;
    if (backfillDone) return;

    try {
      final localCattle = await _db.getCachedCattleRows(includeDeleted: true);
      for (final row in localCattle) {
        await _supabase.upsertUserCattle(
          userId: uid,
          cattleId: row.cattle.id,
          payload: <String, dynamic>{
            ..._cattleToSupabaseMap(row.cattle),
            "deleted": row.deleted,
          },
        );
      }

      final localAlerts = await _db.getCachedAlertRows(includeDeleted: true);
      for (final row in localAlerts) {
        await _supabase.upsertUserAlert(
          userId: uid,
          alertId: row.alert.id,
          payload: <String, dynamic>{
            ..._alertToSupabaseMap(row.alert),
            "deleted": row.deleted,
          },
        );
      }

      final localCowRecords = await _db.getCowRows(includeDeleted: true);
      for (final row in localCowRecords) {
        await _supabase.upsertUserCowRecord(
          userId: uid,
          cowId: row.cow.cowId,
          payload: <String, dynamic>{
            "name": row.cow.name,
            "breed": row.cow.breed,
            "age": row.cow.age,
            "location": row.cow.location,
            "embedding_vector": row.cow.embeddingVector,
            "deleted": row.deleted,
          },
        );
      }

      final localHealthLogs = await _db.getHealthLogs(includeDeleted: true);
      for (final row in localHealthLogs) {
        final remoteId = row.remoteId.trim();
        if (remoteId.isEmpty) continue;
        await _supabase.upsertUserHealthLog(
          userId: uid,
          logId: remoteId,
          payload: <String, dynamic>{
            "cow_id": row.cowId,
            "acoustic_result": row.acousticResult,
            "skin_result": row.skinResult,
            "risk_score": row.riskScore,
            "risk_level": row.riskLevel,
            "health_status": row.healthStatus,
            "recommendations": row.recommendations,
            "timestamp_ms": row.timestamp.millisecondsSinceEpoch,
            "deleted": row.deleted,
          },
        );
      }

      final localAssistantMessages =
          await _db.getAssistantMessages(includeDeleted: true);
      for (final row in localAssistantMessages) {
        final remoteId = row.remoteId.trim();
        if (remoteId.isEmpty) continue;
        await _supabase.upsertUserAssistantMessage(
          userId: uid,
          messageId: remoteId,
          payload: <String, dynamic>{
            "role": row.role,
            "text": row.text,
            "source": row.source,
            "timestamp_ms": row.timestamp.millisecondsSinceEpoch,
            "deleted": row.deleted,
          },
        );
      }

      final profile = await _db.getCachedProfileRow();
      if (profile != null) {
        await _supabase.upsertProfile(
          userId: uid,
          profile: _profileToSupabaseMap(profile.user),
        );
      }

      await _prefs?.setBool(_supabaseBackfillKeyFor(uid), true);
    } catch (_) {
      // Keep sync flow resilient; next sync attempt can retry.
    }
  }

  Future<void> _pullSupabaseProfile({bool seedFromSession = false}) async {
    if (!_supabase.isAvailable) return;
    final uid = userId;
    if (uid == null) return;

    try {
      final remote = await _supabase.fetchProfile(userId: uid);
      if (remote == null) {
        if (seedFromSession) {
          await _seedSupabaseProfileFromSession(uid);
        }
        return;
      }

      await _mergeSupabaseProfile(remote);
    } catch (_) {
      // Ignore profile pull failures so local/offline flows keep working.
    }
  }

  Future<void> _seedSupabaseProfileFromSession(String uid) async {
    final local = await _db.getCachedProfileRow();
    final session = authSession;
    final base = local?.user ??
        UserProfile(
          name: "User",
          role: "Dairy Farmer",
          phone: "",
          location: "Not provided",
          email: "",
          membership: "Supabase User",
          totalCattle: 0,
          totalScans: 0,
          totalAlerts: 0,
        );

    final merged = base.copyWith(
      name: (session?.name.trim().isNotEmpty ?? false)
          ? session!.name.trim()
          : base.name,
      email: (session?.email.trim().isNotEmpty ?? false)
          ? session!.email.trim()
          : base.email,
      phone: (session?.phone.trim().isNotEmpty ?? false)
          ? session!.phone.trim()
          : base.phone,
      membership: "Supabase User",
    );

    await _db.upsertCachedUser(merged);
    await _supabase.upsertProfile(
      userId: uid,
      profile: _profileToSupabaseMap(merged),
    );
  }

  Future<void> _upsertSupabaseProfile(UserProfile profile) async {
    if (!_supabase.isAvailable) return;
    final uid = userId;
    if (uid == null) return;
    try {
      await _supabase.upsertProfile(
        userId: uid,
        profile: _profileToSupabaseMap(profile),
      );
    } catch (_) {
      // Fall back to local + queue if remote write fails.
    }
  }

  int _readInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? "") ?? 0.0;
  }

  int _readTimestampMs(dynamic value) {
    if (value is num) return value.toInt();
    final raw = value?.toString().trim() ?? "";
    if (raw.isEmpty) return 0;
    final asInt = int.tryParse(raw);
    if (asInt != null) return asInt;
    final asDate = DateTime.tryParse(raw);
    return asDate?.toUtc().millisecondsSinceEpoch ?? 0;
  }

  bool _readBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == "true" || normalized == "1";
  }

  List<double> _readDoubleList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => (e as num?)?.toDouble() ?? 0.0)
          .toList(growable: false);
    }
    if (value is String) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) {
          return decoded
              .map((e) => (e as num?)?.toDouble() ?? 0.0)
              .toList(growable: false);
        }
      } catch (_) {}
    }
    return const <double>[];
  }

  Map<String, dynamic> _readJsonMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          return decoded.map((k, v) => MapEntry(k.toString(), v));
        }
      } catch (_) {}
    }
    return <String, dynamic>{};
  }

  UserProfile _profileFromSupabaseMap(Map<String, dynamic> data) {
    return UserProfile(
      name: (data["name"] ?? "").toString().trim().isEmpty
          ? "User"
          : (data["name"] ?? "").toString().trim(),
      role: (data["role"] ?? "").toString().trim().isEmpty
          ? "Dairy Farmer"
          : (data["role"] ?? "").toString().trim(),
      phone: (data["phone"] ?? "").toString().trim(),
      location: (data["location"] ?? "").toString().trim().isEmpty
          ? "Not provided"
          : (data["location"] ?? "").toString().trim(),
      email: (data["email"] ?? "").toString().trim(),
      membership: (data["membership"] ?? "").toString().trim().isEmpty
          ? "Supabase User"
          : (data["membership"] ?? "").toString().trim(),
      totalCattle: _readInt(data["total_cattle"] ?? data["totalCattle"]),
      totalScans: _readInt(data["total_scans"] ?? data["totalScans"]),
      totalAlerts: _readInt(data["total_alerts"] ?? data["totalAlerts"]),
    );
  }

  Map<String, dynamic> _profileToSupabaseMap(UserProfile user) {
    return <String, dynamic>{
      "name": user.name,
      "role": user.role,
      "phone": user.phone,
      "location": user.location,
      "email": user.email,
      "membership": user.membership,
      "total_cattle": user.totalCattle,
      "total_scans": user.totalScans,
      "total_alerts": user.totalAlerts,
    };
  }

  Map<String, dynamic> _cattleToMap(Cattle cattle) {
    return <String, dynamic>{
      "id": cattle.id,
      "name": cattle.name,
      "breed": cattle.breed,
      "age": cattle.age,
      "muzzleId": cattle.muzzleId,
      "healthScore": cattle.healthScore,
      "status": cattle.status,
      "location": cattle.location,
      "lastScan": cattle.lastScan,
      "digitalTwinActive": cattle.digitalTwinActive,
      "alerts": cattle.alerts,
    };
  }

  Map<String, dynamic> _cattleToSupabaseMap(Cattle cattle) {
    return <String, dynamic>{
      "name": cattle.name,
      "breed": cattle.breed,
      "age": cattle.age,
      "muzzle_id": cattle.muzzleId,
      "health_score": cattle.healthScore,
      "status": cattle.status,
      "location": cattle.location,
      "last_scan": cattle.lastScan,
      "digital_twin_active": cattle.digitalTwinActive,
      "alerts": cattle.alerts,
    };
  }

  Map<String, dynamic> _alertToMap(FarmAlert alert) {
    return <String, dynamic>{
      "id": alert.id,
      "cattleId": alert.cattleId,
      "cattleName": alert.cattleName,
      "cattleBreed": alert.cattleBreed,
      "type": alert.type,
      "title": alert.title,
      "description": alert.description,
      "time": alert.time,
      "read": alert.read,
      "actionRequired": alert.actionRequired,
    };
  }

  Map<String, dynamic> _alertToSupabaseMap(FarmAlert alert) {
    return <String, dynamic>{
      "cattle_id": alert.cattleId,
      "cattle_name": alert.cattleName,
      "cattle_breed": alert.cattleBreed,
      "type": alert.type,
      "title": alert.title,
      "description": alert.description,
      "time": alert.time,
      "read": alert.read,
      "action_required": alert.actionRequired,
    };
  }

  Map<String, dynamic> _profileToMap(UserProfile user) {
    return <String, dynamic>{
      "name": user.name,
      "role": user.role,
      "phone": user.phone,
      "location": user.location,
      "email": user.email,
      "membership": user.membership,
      "totalCattle": user.totalCattle,
      "totalScans": user.totalScans,
      "totalAlerts": user.totalAlerts,
    };
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

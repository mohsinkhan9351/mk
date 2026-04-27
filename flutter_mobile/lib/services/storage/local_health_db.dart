import "dart:convert";
import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:path/path.dart" as path;
import "package:sqflite_common_ffi/sqflite_ffi.dart";

import "../../models/app_models.dart";

class CowRecord {
  const CowRecord({
    required this.cowId,
    required this.name,
    required this.breed,
    required this.age,
    required this.location,
    required this.embeddingVector,
  });

  final String cowId;
  final String name;
  final String breed;
  final int age;
  final String location;
  final List<double> embeddingVector;

  Map<String, Object?> toMap() {
    final safeEmbedding = embeddingVector
        .map((v) => v.isFinite ? v : 0.0)
        .toList(growable: false);
    return <String, Object?>{
      "cow_id": cowId,
      "name": name,
      "breed": breed,
      "age": age,
      "location": location,
      "embedding_vector": jsonEncode(safeEmbedding),
    };
  }

  factory CowRecord.fromMap(Map<String, Object?> row) {
    final rawEmbedding = (row["embedding_vector"] as String? ?? "[]");
    List<double> embedding;
    try {
      final decoded = jsonDecode(rawEmbedding) as List<dynamic>;
      embedding = decoded.map((e) => (e as num).toDouble()).toList();
    } catch (_) {
      embedding = const <double>[];
    }
    return CowRecord(
      cowId: (row["cow_id"] ?? "").toString(),
      name: (row["name"] ?? "").toString(),
      breed: (row["breed"] ?? "").toString(),
      age: (row["age"] as num?)?.toInt() ?? 0,
      location: (row["location"] ?? "").toString(),
      embeddingVector: embedding,
    );
  }
}

class StoredCowRow {
  const StoredCowRow({
    required this.cow,
    required this.updatedAt,
    required this.deleted,
  });

  final CowRecord cow;
  final int updatedAt;
  final bool deleted;
}

class HealthLogRecord {
  const HealthLogRecord({
    required this.id,
    required this.cowId,
    required this.acousticResult,
    required this.skinResult,
    required this.riskScore,
    required this.riskLevel,
    required this.healthStatus,
    required this.recommendations,
    required this.timestamp,
    this.remoteId = "",
    this.updatedAt = 0,
    this.deleted = false,
  });

  final int id;
  final String cowId;
  final Map<String, dynamic> acousticResult;
  final Map<String, dynamic> skinResult;
  final double riskScore;
  final String riskLevel;
  final String healthStatus;
  final String recommendations;
  final DateTime timestamp;
  final String remoteId;
  final int updatedAt;
  final bool deleted;

  factory HealthLogRecord.fromMap(Map<String, Object?> row) {
    Map<String, dynamic> decodeJson(String raw) {
      try {
        return jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }

    return HealthLogRecord(
      id: (row["id"] as num?)?.toInt() ?? 0,
      cowId: (row["cow_id"] ?? "").toString(),
      acousticResult: decodeJson((row["acoustic_result"] ?? "{}").toString()),
      skinResult: decodeJson((row["skin_result"] ?? "{}").toString()),
      riskScore: (row["risk_score"] as num?)?.toDouble() ?? 0,
      riskLevel: (row["risk_level"] ?? "").toString(),
      healthStatus: (row["health_status"] ?? "").toString(),
      recommendations: (row["recommendations"] ?? "").toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (row["timestamp"] as num?)?.toInt() ?? 0,
      ),
      remoteId: (row["remote_id"] ?? "").toString(),
      updatedAt: (row["updated_at"] as num?)?.toInt() ?? 0,
      deleted: ((row["deleted"] as num?)?.toInt() ?? 0) != 0,
    );
  }
}

class CachedCattleRow {
  const CachedCattleRow({
    required this.cattle,
    required this.updatedAt,
    required this.deleted,
  });

  final Cattle cattle;
  final int updatedAt;
  final bool deleted;
}

class CachedAlertRow {
  const CachedAlertRow({
    required this.alert,
    required this.updatedAt,
    required this.deleted,
  });

  final FarmAlert alert;
  final int updatedAt;
  final bool deleted;
}

class CachedProfileRow {
  const CachedProfileRow({
    required this.user,
    required this.updatedAt,
  });

  final UserProfile user;
  final int updatedAt;
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.userId,
    required this.entityType,
    required this.action,
    required this.payload,
    required this.createdAt,
  });

  final int id;
  final String userId;
  final String entityType;
  final String action;
  final Map<String, dynamic> payload;
  final int createdAt;
}

class CowMatch {
  const CowMatch({
    required this.cow,
    required this.similarity,
  });

  final CowRecord cow;
  final double similarity;
}

class AssistantMessageRecord {
  const AssistantMessageRecord({
    required this.id,
    required this.role,
    required this.text,
    required this.source,
    required this.timestamp,
    this.remoteId = "",
    this.updatedAt = 0,
    this.deleted = false,
  });

  final int id;
  final String role;
  final String text;
  final String source;
  final DateTime timestamp;
  final String remoteId;
  final int updatedAt;
  final bool deleted;

  factory AssistantMessageRecord.fromMap(Map<String, Object?> row) {
    return AssistantMessageRecord(
      id: (row["id"] as num?)?.toInt() ?? 0,
      role: (row["role"] ?? "").toString(),
      text: (row["text"] ?? "").toString(),
      source: (row["source"] ?? "").toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (row["timestamp"] as num?)?.toInt() ?? 0,
      ),
      remoteId: (row["remote_id"] ?? "").toString(),
      updatedAt: (row["updated_at"] as num?)?.toInt() ?? 0,
      deleted: ((row["deleted"] as num?)?.toInt() ?? 0) != 0,
    );
  }
}

class LocalHealthDb {
  LocalHealthDb._();

  static final LocalHealthDb instance = LocalHealthDb._();
  static const String _dbName = "pranag_offline.db";
  static const int _dbVersion = 4;
  static const String _defaultUserId = "device_local";
  static bool _factoryReady = false;
  static final math.Random _random = math.Random();

  Database? _db;
  String _activeUserId = _defaultUserId;

  String get activeUserId => _activeUserId;

  Future<void> initialize() async {
    if (_db != null) return;
    _ensureFactoryForDesktop();

    final dbPath = await getDatabasesPath();
    final fullPath = path.join(dbPath, _dbName);
    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute("""
          CREATE TABLE cows(
            cow_id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            name TEXT NOT NULL,
            breed TEXT NOT NULL,
            age INTEGER NOT NULL,
            location TEXT NOT NULL,
            embedding_vector TEXT NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0
          );
        """);
        await db.execute("""
          CREATE TABLE health_logs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            remote_id TEXT NOT NULL,
            cow_id TEXT NOT NULL,
            acoustic_result TEXT NOT NULL,
            skin_result TEXT NOT NULL,
            risk_score REAL NOT NULL,
            risk_level TEXT NOT NULL,
            health_status TEXT NOT NULL,
            recommendations TEXT NOT NULL,
            timestamp INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0
          );
        """);
        await _createCacheTables(db);
        await _createAssistantMessageTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createCacheTables(db);
        }
        if (oldVersion < 3) {
          await _createAssistantMessageTable(db);
        }
        await _migrateColumns(db);
      },
    );

    await _migrateColumns(_db!);
    await _claimLegacyRows(_db!);
    await _backfillRemoteIds(_db!);
    await _createIndexes(_db!);
  }

  Future<void> setActiveUser(String? userId) async {
    _activeUserId = _normalizeUserId(userId);
    final db = await _database;
    await _claimLegacyRows(db);
    await _backfillRemoteIds(db);
  }

  Future<void> _createCacheTables(Database db) async {
    await db.execute("""
      CREATE TABLE IF NOT EXISTS cattle_cache(
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        breed TEXT NOT NULL,
        age INTEGER NOT NULL,
        muzzle_id TEXT NOT NULL,
        health_score INTEGER NOT NULL,
        status TEXT NOT NULL,
        location TEXT NOT NULL,
        last_scan TEXT NOT NULL,
        digital_twin_active INTEGER NOT NULL,
        alerts INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0
      );
    """);

    await db.execute("""
      CREATE TABLE IF NOT EXISTS alerts_cache(
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        cattle_id TEXT NOT NULL,
        cattle_name TEXT NOT NULL,
        cattle_breed TEXT NOT NULL,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        time TEXT NOT NULL,
        read INTEGER NOT NULL,
        action_required INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0
      );
    """);

    await db.execute("""
      CREATE TABLE IF NOT EXISTS user_profile(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        phone TEXT NOT NULL,
        location TEXT NOT NULL,
        email TEXT NOT NULL,
        membership TEXT NOT NULL,
        total_cattle INTEGER NOT NULL,
        total_scans INTEGER NOT NULL,
        total_alerts INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    """);

    await db.execute("""
      CREATE TABLE IF NOT EXISTS sync_queue(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        action TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at INTEGER NOT NULL
      );
    """);
  }

  Future<void> _createAssistantMessageTable(Database db) async {
    await db.execute("""
      CREATE TABLE IF NOT EXISTS assistant_messages(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        remote_id TEXT NOT NULL,
        role TEXT NOT NULL,
        text TEXT NOT NULL,
        source TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0
      );
    """);
  }

  Future<void> _migrateColumns(Database db) async {
    await _addColumnIfMissing(
        db, "cows", "user_id", "TEXT NOT NULL DEFAULT ''");
    await _addColumnIfMissing(
        db, "cows", "updated_at", "INTEGER NOT NULL DEFAULT 0");
    await _addColumnIfMissing(
        db, "cows", "deleted", "INTEGER NOT NULL DEFAULT 0");

    await _addColumnIfMissing(
      db,
      "health_logs",
      "user_id",
      "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      db,
      "health_logs",
      "remote_id",
      "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      db,
      "health_logs",
      "updated_at",
      "INTEGER NOT NULL DEFAULT 0",
    );
    await _addColumnIfMissing(
      db,
      "health_logs",
      "deleted",
      "INTEGER NOT NULL DEFAULT 0",
    );

    await _addColumnIfMissing(
      db,
      "assistant_messages",
      "user_id",
      "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      db,
      "assistant_messages",
      "remote_id",
      "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      db,
      "assistant_messages",
      "updated_at",
      "INTEGER NOT NULL DEFAULT 0",
    );
    await _addColumnIfMissing(
      db,
      "assistant_messages",
      "deleted",
      "INTEGER NOT NULL DEFAULT 0",
    );

    await _addColumnIfMissing(
      db,
      "cattle_cache",
      "user_id",
      "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      db,
      "alerts_cache",
      "user_id",
      "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      db,
      "sync_queue",
      "user_id",
      "TEXT NOT NULL DEFAULT ''",
    );
  }

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final info = await db.rawQuery("PRAGMA table_info($table)");
    final has = info.any((row) => (row["name"] ?? "").toString() == column);
    if (has) return;
    await db.execute("ALTER TABLE $table ADD COLUMN $column $definition");
  }

  Future<void> _claimLegacyRows(Database db) async {
    final uid = _activeUserId;
    for (final table in const <String>[
      "cows",
      "health_logs",
      "assistant_messages",
      "cattle_cache",
      "alerts_cache",
      "sync_queue",
    ]) {
      await db.update(
        table,
        <String, Object?>{"user_id": uid},
        where: "user_id IS NULL OR user_id = ''",
      );
    }

    final legacyProfile = await db.query(
      "user_profile",
      where: "id = ?",
      whereArgs: const <Object?>["me"],
      limit: 1,
    );
    final currentProfile = await db.query(
      "user_profile",
      where: "id = ?",
      whereArgs: <Object?>[uid],
      limit: 1,
    );
    if (legacyProfile.isNotEmpty && currentProfile.isEmpty) {
      await db.update(
        "user_profile",
        <String, Object?>{"id": uid},
        where: "id = ?",
        whereArgs: const <Object?>["me"],
      );
    }
  }

  Future<void> _backfillRemoteIds(Database db) async {
    final logs = await db.query("health_logs");
    for (final row in logs) {
      final id = (row["id"] as num?)?.toInt() ?? 0;
      if (id <= 0) continue;
      final uid = _normalizeUserId((row["user_id"] ?? "").toString());
      final remoteId = (row["remote_id"] ?? "").toString().trim();
      final timestamp = (row["timestamp"] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      final updatedAt = (row["updated_at"] as num?)?.toInt() ?? 0;
      if (remoteId.isEmpty || updatedAt <= 0) {
        await db.update(
          "health_logs",
          <String, Object?>{
            "remote_id": remoteId.isEmpty ? "log-$uid-$id" : remoteId,
            "updated_at": updatedAt > 0 ? updatedAt : timestamp,
          },
          where: "id = ?",
          whereArgs: <Object?>[id],
        );
      }
    }

    final messages = await db.query("assistant_messages");
    for (final row in messages) {
      final id = (row["id"] as num?)?.toInt() ?? 0;
      if (id <= 0) continue;
      final uid = _normalizeUserId((row["user_id"] ?? "").toString());
      final remoteId = (row["remote_id"] ?? "").toString().trim();
      final timestamp = (row["timestamp"] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      final updatedAt = (row["updated_at"] as num?)?.toInt() ?? 0;
      if (remoteId.isEmpty || updatedAt <= 0) {
        await db.update(
          "assistant_messages",
          <String, Object?>{
            "remote_id": remoteId.isEmpty ? "msg-$uid-$id" : remoteId,
            "updated_at": updatedAt > 0 ? updatedAt : timestamp,
          },
          where: "id = ?",
          whereArgs: <Object?>[id],
        );
      }
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      "CREATE UNIQUE INDEX IF NOT EXISTS idx_health_logs_user_remote ON health_logs(user_id, remote_id)",
    );
    await db.execute(
      "CREATE UNIQUE INDEX IF NOT EXISTS idx_assistant_user_remote ON assistant_messages(user_id, remote_id)",
    );
    await db.execute(
      "CREATE INDEX IF NOT EXISTS idx_sync_queue_user_created ON sync_queue(user_id, created_at)",
    );
    await db.execute(
      "CREATE INDEX IF NOT EXISTS idx_cows_user_deleted ON cows(user_id, deleted)",
    );
    await db.execute(
      "CREATE INDEX IF NOT EXISTS idx_cattle_cache_user_deleted ON cattle_cache(user_id, deleted)",
    );
    await db.execute(
      "CREATE INDEX IF NOT EXISTS idx_alerts_cache_user_deleted ON alerts_cache(user_id, deleted)",
    );
  }

  Future<void> upsertCow(
    CowRecord cow, {
    int? updatedAt,
    bool deleted = false,
    bool enqueueSync = true,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      "cows",
      <String, Object?>{
        ...cow.toMap(),
        "user_id": uid,
        "updated_at": ts,
        "deleted": _boolToInt(deleted),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (enqueueSync) {
      await enqueueSyncItem(
        entityType: "cow_records",
        action: deleted ? "delete" : "upsert",
        payload: <String, dynamic>{
          "id": cow.cowId,
          "name": cow.name,
          "breed": cow.breed,
          "age": cow.age,
          "location": cow.location,
          "embeddingVector": cow.embeddingVector,
          "updatedAt": ts,
        },
        userId: uid,
      );
    }
  }

  Future<CowRecord?> getCowById(
    String cowId, {
    bool includeDeleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rows = await db.query(
      "cows",
      where: includeDeleted
          ? "user_id = ? AND cow_id = ?"
          : "user_id = ? AND cow_id = ? AND deleted = 0",
      whereArgs: <Object?>[uid, cowId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CowRecord.fromMap(rows.first);
  }

  Future<List<StoredCowRow>> getCowRows({
    bool includeDeleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rows = await db.query(
      "cows",
      where: includeDeleted ? "user_id = ?" : "user_id = ? AND deleted = 0",
      whereArgs: <Object?>[uid],
      orderBy: "name ASC",
    );
    return rows.map((row) {
      final map = Map<String, Object?>.from(row);
      return StoredCowRow(
        cow: CowRecord.fromMap(map),
        updatedAt: (map["updated_at"] as num?)?.toInt() ?? 0,
        deleted: _intToBool(map["deleted"]),
      );
    }).toList(growable: false);
  }

  Future<List<CowRecord>> getAllCows({
    bool includeDeleted = false,
    String? userId,
  }) async {
    final rows =
        await getCowRows(includeDeleted: includeDeleted, userId: userId);
    return rows.map((r) => r.cow).toList(growable: false);
  }

  Future<void> markCowDeleted(
    String cowId, {
    bool enqueueSync = true,
    int? updatedAt,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.update(
      "cows",
      <String, Object?>{"deleted": 1, "updated_at": ts},
      where: "user_id = ? AND cow_id = ?",
      whereArgs: <Object?>[uid, cowId],
    );
    if (enqueueSync) {
      await enqueueSyncItem(
        entityType: "cow_records",
        action: "delete",
        payload: <String, dynamic>{"id": cowId, "updatedAt": ts},
        userId: uid,
      );
    }
  }

  Future<void> deleteCowAndHealthLogs(
    String cowId, {
    bool enqueueSync = true,
    String? userId,
  }) async {
    final uid = _effectiveUserId(userId);
    await markCowDeleted(cowId, enqueueSync: enqueueSync, userId: uid);
    final logs = await getHealthLogs(
      cowId: cowId,
      includeDeleted: false,
      userId: uid,
    );
    for (final log in logs) {
      final remoteId = log.remoteId.trim();
      if (remoteId.isEmpty) continue;
      await markHealthLogDeleted(
        remoteId,
        enqueueSync: enqueueSync,
        userId: uid,
      );
    }
  }

  Future<CowMatch?> findBestMatch(
    List<double> embedding, {
    required double acceptThreshold,
  }) async {
    final normalizedQuery = _l2Normalize(embedding);
    if (normalizedQuery.isEmpty) return null;

    final cows = await getAllCows();
    CowRecord? bestCow;
    var bestSimilarity = -1.0;
    for (final cow in cows) {
      final candidate = _l2Normalize(cow.embeddingVector);
      if (candidate.isEmpty || candidate.length != normalizedQuery.length) {
        continue;
      }
      final similarity = _cosineSimilarity(normalizedQuery, candidate);
      if (similarity > bestSimilarity) {
        bestSimilarity = similarity;
        bestCow = cow;
      }
    }
    if (bestCow == null || bestSimilarity < acceptThreshold) return null;
    return CowMatch(cow: bestCow, similarity: bestSimilarity);
  }

  Future<int> insertHealthLog({
    required String cowId,
    required Map<String, dynamic> acousticResult,
    required Map<String, dynamic> skinResult,
    required double riskScore,
    required String riskLevel,
    required String healthStatus,
    required String recommendations,
    DateTime? timestamp,
    String? remoteId,
    int? updatedAt,
    bool deleted = false,
    bool enqueueSync = true,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = (timestamp ?? DateTime.now()).millisecondsSinceEpoch;
    final updateTs = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    final rid = (remoteId?.trim().isNotEmpty ?? false)
        ? remoteId!.trim()
        : _newRemoteId("log", uid);

    final existing = await db.query(
      "health_logs",
      columns: const <String>["id"],
      where: "user_id = ? AND remote_id = ?",
      whereArgs: <Object?>[uid, rid],
      limit: 1,
    );

    final row = <String, Object?>{
      "user_id": uid,
      "remote_id": rid,
      "cow_id": cowId,
      "acoustic_result": jsonEncode(acousticResult),
      "skin_result": jsonEncode(skinResult),
      "risk_score": riskScore,
      "risk_level": riskLevel,
      "health_status": healthStatus,
      "recommendations": recommendations,
      "timestamp": ts,
      "updated_at": updateTs,
      "deleted": _boolToInt(deleted),
    };

    int id;
    if (existing.isEmpty) {
      id = await db.insert("health_logs", row);
    } else {
      id = (existing.first["id"] as num?)?.toInt() ?? 0;
      await db.update("health_logs", row,
          where: "id = ?", whereArgs: <Object?>[id]);
    }

    if (enqueueSync) {
      await enqueueSyncItem(
        entityType: "health_logs",
        action: deleted ? "delete" : "upsert",
        payload: <String, dynamic>{
          "id": rid,
          "cowId": cowId,
          "acousticResult": acousticResult,
          "skinResult": skinResult,
          "riskScore": riskScore,
          "riskLevel": riskLevel,
          "healthStatus": healthStatus,
          "recommendations": recommendations,
          "timestamp": ts,
          "updatedAt": updateTs,
        },
        userId: uid,
      );
    }
    return id;
  }

  Future<void> markHealthLogDeleted(
    String remoteId, {
    bool enqueueSync = true,
    int? updatedAt,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rid = remoteId.trim();
    if (rid.isEmpty) return;
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.update(
      "health_logs",
      <String, Object?>{"deleted": 1, "updated_at": ts},
      where: "user_id = ? AND remote_id = ?",
      whereArgs: <Object?>[uid, rid],
    );
    if (enqueueSync) {
      await enqueueSyncItem(
        entityType: "health_logs",
        action: "delete",
        payload: <String, dynamic>{"id": rid, "updatedAt": ts},
        userId: uid,
      );
    }
  }

  Future<List<HealthLogRecord>> getHealthLogs({
    String? cowId,
    bool includeDeleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final whereParts = <String>["user_id = ?"];
    final args = <Object?>[uid];
    if (!includeDeleted) whereParts.add("deleted = 0");
    if (cowId != null && cowId.trim().isNotEmpty) {
      whereParts.add("cow_id = ?");
      args.add(cowId.trim());
    }
    final rows = await db.query(
      "health_logs",
      where: whereParts.join(" AND "),
      whereArgs: args,
      orderBy: "timestamp DESC, id DESC",
    );
    return rows
        .map((row) => HealthLogRecord.fromMap(Map<String, Object?>.from(row)))
        .toList(growable: false);
  }

  Future<int> insertAssistantMessage({
    required String role,
    required String text,
    required String source,
    DateTime? timestamp,
    String? remoteId,
    int? updatedAt,
    bool deleted = false,
    bool enqueueSync = true,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = (timestamp ?? DateTime.now()).millisecondsSinceEpoch;
    final updateTs = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    final rid = (remoteId?.trim().isNotEmpty ?? false)
        ? remoteId!.trim()
        : _newRemoteId("msg", uid);

    final existing = await db.query(
      "assistant_messages",
      columns: const <String>["id"],
      where: "user_id = ? AND remote_id = ?",
      whereArgs: <Object?>[uid, rid],
      limit: 1,
    );

    final row = <String, Object?>{
      "user_id": uid,
      "remote_id": rid,
      "role": role,
      "text": text,
      "source": source,
      "timestamp": ts,
      "updated_at": updateTs,
      "deleted": _boolToInt(deleted),
    };

    int id;
    if (existing.isEmpty) {
      id = await db.insert("assistant_messages", row);
    } else {
      id = (existing.first["id"] as num?)?.toInt() ?? 0;
      await db.update(
        "assistant_messages",
        row,
        where: "id = ?",
        whereArgs: <Object?>[id],
      );
    }

    if (enqueueSync) {
      await enqueueSyncItem(
        entityType: "assistant_messages",
        action: deleted ? "delete" : "upsert",
        payload: <String, dynamic>{
          "id": rid,
          "role": role,
          "text": text,
          "source": source,
          "timestamp": ts,
          "updatedAt": updateTs,
        },
        userId: uid,
      );
    }
    return id;
  }

  Future<void> markAssistantMessageDeleted(
    String remoteId, {
    bool enqueueSync = true,
    int? updatedAt,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rid = remoteId.trim();
    if (rid.isEmpty) return;
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.update(
      "assistant_messages",
      <String, Object?>{"deleted": 1, "updated_at": ts},
      where: "user_id = ? AND remote_id = ?",
      whereArgs: <Object?>[uid, rid],
    );
    if (enqueueSync) {
      await enqueueSyncItem(
        entityType: "assistant_messages",
        action: "delete",
        payload: <String, dynamic>{"id": rid, "updatedAt": ts},
        userId: uid,
      );
    }
  }

  Future<List<AssistantMessageRecord>> getAssistantMessages({
    int? limit,
    bool includeDeleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rows = await db.query(
      "assistant_messages",
      where: includeDeleted ? "user_id = ?" : "user_id = ? AND deleted = 0",
      whereArgs: <Object?>[uid],
      orderBy: "timestamp ASC, id ASC",
      limit: limit,
    );
    return rows
        .map((row) =>
            AssistantMessageRecord.fromMap(Map<String, Object?>.from(row)))
        .toList(growable: false);
  }

  Future<void> clearAssistantMessages({
    bool enqueueSync = true,
    String? userId,
  }) async {
    final uid = _effectiveUserId(userId);
    if (enqueueSync) {
      final existing = await getAssistantMessages(
        includeDeleted: false,
        userId: uid,
      );
      for (final row in existing) {
        final rid = row.remoteId.trim();
        if (rid.isEmpty) continue;
        await enqueueSyncItem(
          entityType: "assistant_messages",
          action: "delete",
          payload: <String, dynamic>{
            "id": rid,
            "updatedAt": DateTime.now().millisecondsSinceEpoch,
          },
          userId: uid,
        );
      }
    }
    final db = await _database;
    await db.delete("assistant_messages",
        where: "user_id = ?", whereArgs: <Object?>[uid]);
  }

  Future<void> clearCachedCattle({String? userId}) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    await db.delete("cattle_cache",
        where: "user_id = ?", whereArgs: <Object?>[uid]);
  }

  Future<void> clearCachedAlerts({String? userId}) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    await db.delete("alerts_cache",
        where: "user_id = ?", whereArgs: <Object?>[uid]);
  }

  Future<void> upsertCachedCattle(
    Cattle cattle, {
    int? updatedAt,
    bool deleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      "cattle_cache",
      <String, Object?>{
        "id": cattle.id,
        "user_id": uid,
        "name": cattle.name,
        "breed": cattle.breed,
        "age": cattle.age,
        "muzzle_id": cattle.muzzleId,
        "health_score": cattle.healthScore,
        "status": cattle.status,
        "location": cattle.location,
        "last_scan": cattle.lastScan,
        "digital_twin_active": _boolToInt(cattle.digitalTwinActive),
        "alerts": cattle.alerts,
        "updated_at": ts,
        "deleted": _boolToInt(deleted),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertCachedAlert(
    FarmAlert alert, {
    int? updatedAt,
    bool deleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      "alerts_cache",
      <String, Object?>{
        "id": alert.id,
        "user_id": uid,
        "cattle_id": alert.cattleId,
        "cattle_name": alert.cattleName,
        "cattle_breed": alert.cattleBreed,
        "type": alert.type,
        "title": alert.title,
        "description": alert.description,
        "time": alert.time,
        "read": _boolToInt(alert.read),
        "action_required": _boolToInt(alert.actionRequired),
        "updated_at": ts,
        "deleted": _boolToInt(deleted),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertCachedUser(
    UserProfile user, {
    int? updatedAt,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final ts = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      "user_profile",
      <String, Object?>{
        "id": uid,
        "name": user.name,
        "role": user.role,
        "phone": user.phone,
        "location": user.location,
        "email": user.email,
        "membership": user.membership,
        "total_cattle": user.totalCattle,
        "total_scans": user.totalScans,
        "total_alerts": user.totalAlerts,
        "updated_at": ts,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<CachedCattleRow>> getCachedCattleRows({
    bool includeDeleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rows = await db.query(
      "cattle_cache",
      where: includeDeleted ? "user_id = ?" : "user_id = ? AND deleted = 0",
      whereArgs: <Object?>[uid],
      orderBy: "name ASC",
    );
    return rows.map(_mapCachedCattleRow).toList(growable: false);
  }

  Future<List<CachedAlertRow>> getCachedAlertRows({
    bool includeDeleted = false,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rows = await db.query(
      "alerts_cache",
      where: includeDeleted ? "user_id = ?" : "user_id = ? AND deleted = 0",
      whereArgs: <Object?>[uid],
      orderBy: "updated_at DESC",
    );
    return rows.map(_mapCachedAlertRow).toList(growable: false);
  }

  Future<CachedProfileRow?> getCachedProfileRow({String? userId}) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    var rows = await db.query(
      "user_profile",
      where: "id = ?",
      whereArgs: <Object?>[uid],
      limit: 1,
    );
    if (rows.isEmpty && uid != "me") {
      rows = await db.query(
        "user_profile",
        where: "id = ?",
        whereArgs: const <Object?>["me"],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        await db.update(
          "user_profile",
          <String, Object?>{"id": uid},
          where: "id = ?",
          whereArgs: const <Object?>["me"],
        );
      }
    }
    if (rows.isEmpty) return null;
    return _mapCachedProfileRow(rows.first);
  }

  Future<void> markCattleDeleted(String id, {String? userId}) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    await db.update(
      "cattle_cache",
      <String, Object?>{
        "deleted": 1,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      where: "id = ? AND user_id = ?",
      whereArgs: <Object?>[id, uid],
    );
  }

  Future<void> markAlertDeleted(String id, {String? userId}) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    await db.update(
      "alerts_cache",
      <String, Object?>{
        "deleted": 1,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      where: "id = ? AND user_id = ?",
      whereArgs: <Object?>[id, uid],
    );
  }

  Future<int> enqueueSyncItem({
    required String entityType,
    required String action,
    required Map<String, dynamic> payload,
    String? userId,
  }) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    return db.insert(
      "sync_queue",
      <String, Object?>{
        "user_id": uid,
        "entity_type": entityType,
        "action": action,
        "payload": jsonEncode(payload),
        "created_at": DateTime.now().millisecondsSinceEpoch,
      },
    );
  }

  Future<int> enqueueSync({
    required String entityType,
    required String action,
    required Map<String, dynamic> payload,
  }) {
    return enqueueSyncItem(
      entityType: entityType,
      action: action,
      payload: payload,
    );
  }

  Future<List<SyncQueueItem>> getSyncQueue({String? userId}) async {
    final db = await _database;
    final uid = _effectiveUserId(userId);
    final rows = await db.query(
      "sync_queue",
      where: "user_id = ?",
      whereArgs: <Object?>[uid],
      orderBy: "created_at ASC",
    );
    return rows.map(_mapSyncQueueItem).toList(growable: false);
  }

  Future<void> deleteSyncQueueItem(int id) async {
    final db = await _database;
    await db.delete("sync_queue", where: "id = ?", whereArgs: <Object?>[id]);
  }

  Future<void> close() async {
    final db = _db;
    if (db == null) return;
    await db.close();
    _db = null;
  }

  Future<Database> get _database async {
    await initialize();
    return _db!;
  }

  CachedCattleRow _mapCachedCattleRow(Map<String, Object?> row) {
    final cattle = Cattle(
      id: (row["id"] ?? "").toString(),
      name: (row["name"] ?? "").toString(),
      breed: (row["breed"] ?? "").toString(),
      age: (row["age"] as num?)?.toInt() ?? 0,
      muzzleId: (row["muzzle_id"] ?? "").toString(),
      healthScore: (row["health_score"] as num?)?.toInt() ?? 0,
      status: (row["status"] ?? "healthy").toString(),
      location: (row["location"] ?? "").toString(),
      lastScan: (row["last_scan"] ?? "").toString(),
      digitalTwinActive: _intToBool(row["digital_twin_active"]),
      alerts: (row["alerts"] as num?)?.toInt() ?? 0,
    );
    return CachedCattleRow(
      cattle: cattle,
      updatedAt: (row["updated_at"] as num?)?.toInt() ?? 0,
      deleted: _intToBool(row["deleted"]),
    );
  }

  CachedAlertRow _mapCachedAlertRow(Map<String, Object?> row) {
    final alert = FarmAlert(
      id: (row["id"] ?? "").toString(),
      cattleId: (row["cattle_id"] ?? "").toString(),
      cattleName: (row["cattle_name"] ?? "").toString(),
      cattleBreed: (row["cattle_breed"] ?? "").toString(),
      type: (row["type"] ?? "warning").toString(),
      title: (row["title"] ?? "").toString(),
      description: (row["description"] ?? "").toString(),
      time: (row["time"] ?? "").toString(),
      read: _intToBool(row["read"]),
      actionRequired: _intToBool(row["action_required"]),
    );
    return CachedAlertRow(
      alert: alert,
      updatedAt: (row["updated_at"] as num?)?.toInt() ?? 0,
      deleted: _intToBool(row["deleted"]),
    );
  }

  CachedProfileRow _mapCachedProfileRow(Map<String, Object?> row) {
    final profile = UserProfile(
      name: (row["name"] ?? "").toString(),
      role: (row["role"] ?? "").toString(),
      phone: (row["phone"] ?? "").toString(),
      location: (row["location"] ?? "").toString(),
      email: (row["email"] ?? "").toString(),
      membership: (row["membership"] ?? "").toString(),
      totalCattle: (row["total_cattle"] as num?)?.toInt() ?? 0,
      totalScans: (row["total_scans"] as num?)?.toInt() ?? 0,
      totalAlerts: (row["total_alerts"] as num?)?.toInt() ?? 0,
    );
    return CachedProfileRow(
      user: profile,
      updatedAt: (row["updated_at"] as num?)?.toInt() ?? 0,
    );
  }

  SyncQueueItem _mapSyncQueueItem(Map<String, Object?> row) {
    Map<String, dynamic> payload;
    try {
      payload = jsonDecode((row["payload"] ?? "{}").toString())
          as Map<String, dynamic>;
    } catch (_) {
      payload = <String, dynamic>{};
    }

    return SyncQueueItem(
      id: (row["id"] as num?)?.toInt() ?? 0,
      userId: (row["user_id"] ?? "").toString(),
      entityType: (row["entity_type"] ?? "").toString(),
      action: (row["action"] ?? "").toString(),
      payload: payload,
      createdAt: (row["created_at"] as num?)?.toInt() ?? 0,
    );
  }

  int _boolToInt(bool value) => value ? 1 : 0;

  bool _intToBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return false;
  }

  String _normalizeUserId(String? userId) {
    final raw = userId?.trim() ?? "";
    return raw.isEmpty ? _defaultUserId : raw;
  }

  String _effectiveUserId(String? userId) {
    return _normalizeUserId(userId ?? _activeUserId);
  }

  String _newRemoteId(String prefix, String userId) {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final suffix = _random.nextInt(1 << 20).toRadixString(16).padLeft(5, "0");
    return "$prefix-$userId-$ts-$suffix";
  }

  void _ensureFactoryForDesktop() {
    if (_factoryReady || kIsWeb) return;
    final platform = defaultTargetPlatform;
    final isDesktop =
        platform == TargetPlatform.windows || platform == TargetPlatform.linux;
    if (isDesktop) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _factoryReady = true;
  }

  List<double> _l2Normalize(List<double> vector) {
    if (vector.isEmpty) return const <double>[];
    final sanitized =
        vector.map((v) => v.isFinite ? v : 0.0).toList(growable: false);
    var sum = 0.0;
    for (final v in sanitized) {
      sum += v * v;
    }
    if (!sum.isFinite || sum <= 0) return const <double>[];
    final norm = math.sqrt(sum);
    if (!norm.isFinite || norm <= 0) return const <double>[];
    return sanitized
        .map((v) => (v / norm).isFinite ? (v / norm) : 0.0)
        .toList(growable: false);
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.isEmpty || b.isEmpty || a.length != b.length) return -1.0;
    var dot = 0.0;
    for (var i = 0; i < a.length; i += 1) {
      dot += a[i] * b[i];
    }
    return dot;
  }
}

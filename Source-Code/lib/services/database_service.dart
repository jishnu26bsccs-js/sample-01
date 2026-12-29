import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/expected_checkpoint_window.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import '../models/shift_schedule.dart';
import '../models/sync_queue_item.dart';
import 'id_service.dart';

/// Offline-first SQLite persistence layer for assignments (patrol rounds),
/// checkpoints, expected windows, scan events, incidents, alerts, schedules,
/// and the persistent offline sync queue.
///
/// SECURITY RULE: Never store secrets, passwords, signing keys, or access
/// tokens in this database or commit database files to Git.
class DatabaseService {
  DatabaseService({this.idService = const IdService()});

  static const String databaseName = 'patrol_guard_local.db';
  static const int schemaVersion = 3;

  final IdService idService;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _database = await open();
    return _database!;
  }

  Future<Database> open() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return databaseFactory.openDatabase(
        databaseName,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    }

    final databasesPath = await getDatabasesPath();
    final fullPath = '$databasesPath/$databaseName';
    return openDatabase(
      fullPath,
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sites (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        address TEXT,
        timezone TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE guards (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        fullName TEXT NOT NULL,
        role TEXT NOT NULL,
        phone TEXT,
        assignedSiteId TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (assignedSiteId) REFERENCES sites(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE checkpoints (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        siteId TEXT NOT NULL,
        name TEXT NOT NULL,
        locationHint TEXT,
        sequenceOrder INTEGER NOT NULL CHECK(sequenceOrder >= 1),
        windowStartMinutes INTEGER,
        windowEndMinutes INTEGER,
        qrPayload TEXT,
        nfcTagUid TEXT,
        isMandatory INTEGER NOT NULL DEFAULT 1,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (siteId) REFERENCES sites(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_checkpoints_site_order ON checkpoints(siteId, sequenceOrder)',
    );

    await db.execute('''
      CREATE TABLE shift_schedules (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        siteId TEXT NOT NULL,
        assignedGuardId TEXT NOT NULL,
        name TEXT NOT NULL,
        startMinutes INTEGER NOT NULL,
        endMinutes INTEGER NOT NULL,
        daysOfWeekJson TEXT NOT NULL,
        roundIntervalMinutes INTEGER NOT NULL CHECK(roundIntervalMinutes >= 15),
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (siteId) REFERENCES sites(id),
        FOREIGN KEY (assignedGuardId) REFERENCES guards(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE patrol_rounds (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        siteId TEXT NOT NULL,
        assignedGuardId TEXT NOT NULL,
        assignedByGuardId TEXT NOT NULL,
        scheduleId TEXT,
        dueAt TEXT NOT NULL,
        gracePeriodMinutes INTEGER NOT NULL DEFAULT 10,
        startedAt TEXT,
        submittedAt TEXT,
        reviewedAt TEXT,
        reviewedByGuardId TEXT,
        cancelledAt TEXT,
        cancelledByGuardId TEXT,
        cancellationReason TEXT,
        status TEXT NOT NULL,
        closingNote TEXT,
        reviewSummary TEXT,
        parentRoundId TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (siteId) REFERENCES sites(id),
        FOREIGN KEY (assignedGuardId) REFERENCES guards(id)
      )
    ''');

    await _createV2Tables(db);

    await db.execute('''
      CREATE TABLE scan_events (
        id TEXT PRIMARY KEY,
        roundId TEXT NOT NULL,
        siteId TEXT NOT NULL,
        checkpointId TEXT NOT NULL,
        expectedWindowId TEXT,
        guardId TEXT NOT NULL,
        method TEXT NOT NULL,
        status TEXT NOT NULL,
        rawTagValue TEXT,
        note TEXT,
        photoPath TEXT,
        occurredAt TEXT NOT NULL,
        localDisplayTime TEXT,
        syncState TEXT NOT NULL DEFAULT 'localPending',
        classification TEXT NOT NULL DEFAULT 'onTime',
        isOfflineRecorded INTEGER NOT NULL DEFAULT 1,
        clockAnomalyFlag INTEGER NOT NULL DEFAULT 0,
        clockAnomalyReason TEXT,
        isOutOfOrder INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (roundId) REFERENCES patrol_rounds(id),
        FOREIGN KEY (checkpointId) REFERENCES checkpoints(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_scan_events_round_cp ON scan_events(roundId, checkpointId)',
    );

    await db.execute('''
      CREATE TABLE incidents (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        roundId TEXT,
        siteId TEXT NOT NULL,
        checkpointId TEXT,
        reportedByGuardId TEXT NOT NULL,
        category TEXT NOT NULL,
        severity TEXT NOT NULL,
        description TEXT NOT NULL,
        photoPathsJson TEXT NOT NULL DEFAULT '[]',
        status TEXT NOT NULL,
        occurredAt TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (siteId) REFERENCES sites(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE alerts (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL,
        severity TEXT NOT NULL,
        siteId TEXT NOT NULL,
        roundId TEXT,
        checkpointId TEXT,
        incidentId TEXT,
        targetGuardId TEXT,
        message TEXT NOT NULL,
        status TEXT NOT NULL,
        dedupeKey TEXT UNIQUE,
        deliveryChannel TEXT NOT NULL DEFAULT 'localReminder',
        disposition TEXT,
        acknowledgedByGuardId TEXT,
        acknowledgedAt TEXT,
        resolvedByGuardId TEXT,
        resolvedAt TEXT,
        reviewNote TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (siteId) REFERENCES sites(id)
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_alerts_dedupe ON alerts(dedupeKey) WHERE dedupeKey IS NOT NULL',
    );
  }

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expected_checkpoint_windows (
        id TEXT PRIMARY KEY,
        roundId TEXT NOT NULL,
        checkpointId TEXT NOT NULL,
        sequenceOrder INTEGER NOT NULL,
        expectedStartUtc TEXT NOT NULL,
        expectedEndUtc TEXT NOT NULL,
        graceMinutes INTEGER NOT NULL DEFAULT 10,
        isMandatory INTEGER NOT NULL DEFAULT 1,
        isCancelled INTEGER NOT NULL DEFAULT 0,
        isApprovedException INTEGER NOT NULL DEFAULT 0,
        exceptionNote TEXT,
        approvedByGuardId TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (roundId) REFERENCES patrol_rounds(id),
        FOREIGN KEY (checkpointId) REFERENCES checkpoints(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id TEXT PRIMARY KEY,
        entityType TEXT NOT NULL,
        entityId TEXT NOT NULL,
        operation TEXT NOT NULL,
        payloadJson TEXT NOT NULL,
        syncState TEXT NOT NULL DEFAULT 'localPending',
        attemptCount INTEGER NOT NULL DEFAULT 0,
        lastError TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_state ON sync_queue(syncState, createdAt)',
    );
  }

  /// Incremental versioned migrations preserving existing operational records.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createV2Tables(db);
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE scan_events ADD COLUMN expectedWindowId TEXT',
      );
      await db.execute(
        'ALTER TABLE scan_events ADD COLUMN localDisplayTime TEXT',
      );
      await db.execute(
        "ALTER TABLE scan_events ADD COLUMN syncState TEXT NOT NULL DEFAULT 'localPending'",
      );
      await db.execute(
        "ALTER TABLE scan_events ADD COLUMN classification TEXT NOT NULL DEFAULT 'onTime'",
      );
      await db.execute(
        'ALTER TABLE scan_events ADD COLUMN isOfflineRecorded INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        'ALTER TABLE scan_events ADD COLUMN clockAnomalyFlag INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE scan_events ADD COLUMN clockAnomalyReason TEXT',
      );
      await db.execute(
        'ALTER TABLE scan_events ADD COLUMN isOutOfOrder INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('ALTER TABLE alerts ADD COLUMN dedupeKey TEXT');
      await db.execute(
        "ALTER TABLE alerts ADD COLUMN deliveryChannel TEXT NOT NULL DEFAULT 'localReminder'",
      );
      await db.execute('ALTER TABLE alerts ADD COLUMN resolvedByGuardId TEXT');
      await db.execute('ALTER TABLE alerts ADD COLUMN resolvedAt TEXT');
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_alerts_dedupe ON alerts(dedupeKey) WHERE dedupeKey IS NOT NULL',
      );
      await db.execute('ALTER TABLE patrol_rounds ADD COLUMN scheduleId TEXT');
      await db.execute(
        'ALTER TABLE patrol_rounds ADD COLUMN gracePeriodMinutes INTEGER NOT NULL DEFAULT 10',
      );
      await db.execute('ALTER TABLE patrol_rounds ADD COLUMN cancelledAt TEXT');
      await db.execute(
        'ALTER TABLE patrol_rounds ADD COLUMN cancelledByGuardId TEXT',
      );
      await db.execute(
        'ALTER TABLE patrol_rounds ADD COLUMN cancellationReason TEXT',
      );
    }
  }

  /// Atomically writes a [PatrolRound] and its generated expected checkpoint
  /// windows plus an offline queue entry inside a single transaction.
  Future<void> saveScheduledRoundWithWindows({
    required PatrolRound round,
    required List<ExpectedCheckpointWindow> windows,
  }) async {
    _requireNonEmpty(round.id, 'round.id');
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'patrol_rounds',
        round.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final window in windows) {
        await txn.insert(
          'expected_checkpoint_windows',
          window.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _enqueueInTransaction(
        txn: txn,
        entityType: 'patrol_round',
        entityId: round.id,
        operation: 'upsert',
        payload: round.toMap(),
      );
    });
  }

  /// Appends an immutable [ScanEvent] and enqueues it transactionally.
  Future<void> appendScanEvent(ScanEvent event) async {
    _requireNonEmpty(event.id, 'scanEvent.id');
    _requireNonEmpty(event.roundId, 'scanEvent.roundId');
    _requireNonEmpty(event.checkpointId, 'scanEvent.checkpointId');
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'scan_events',
        event.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await _enqueueInTransaction(
        txn: txn,
        entityType: 'scan_event',
        entityId: event.id,
        operation: 'append',
        payload: event.toMap(),
      );
    });
  }

  Future<void> upsertCheckpoint(Checkpoint checkpoint) async {
    _requireNonEmpty(checkpoint.id, 'checkpoint.id');
    _requireNonEmpty(checkpoint.code, 'checkpoint.code');
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'checkpoints',
        checkpoint.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _enqueueInTransaction(
        txn: txn,
        entityType: 'checkpoint',
        entityId: checkpoint.id,
        operation: 'upsert',
        payload: checkpoint.toMap(),
      );
    });
  }

  Future<void> upsertShiftSchedule(ShiftSchedule schedule) async {
    _requireNonEmpty(schedule.id, 'schedule.id');
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'shift_schedules',
        schedule.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _enqueueInTransaction(
        txn: txn,
        entityType: 'shift_schedule',
        entityId: schedule.id,
        operation: 'upsert',
        payload: schedule.toMap(),
      );
    });
  }

  Future<void> saveIncident(Incident incident) async {
    _requireNonEmpty(incident.id, 'incident.id');
    if (incident.description.trim().isEmpty) {
      throw ArgumentError('Incident description cannot be empty.');
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'incidents',
        incident.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _enqueueInTransaction(
        txn: txn,
        entityType: 'incident',
        entityId: incident.id,
        operation: 'upsert',
        payload: incident.toMap(),
      );
    });
  }

  /// Inserts an alert using `dedupeKey` uniqueness to prevent duplicate alerts
  /// for the same missed checkpoint.
  Future<bool> insertAlertIfUnique(Alert alert) async {
    _requireNonEmpty(alert.id, 'alert.id');
    final db = await database;
    return db.transaction<bool>((txn) async {
      if (alert.dedupeKey != null) {
        final existing = await txn.query(
          'alerts',
          columns: ['id'],
          where: 'dedupeKey = ?',
          whereArgs: [alert.dedupeKey],
          limit: 1,
        );
        if (existing.isNotEmpty) return false;
      }
      await txn.insert('alerts', alert.toMap());
      await _enqueueInTransaction(
        txn: txn,
        entityType: 'alert',
        entityId: alert.id,
        operation: 'insert',
        payload: alert.toMap(),
      );
      return true;
    });
  }

  Future<List<SyncQueueItem>> loadPendingQueue() async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'syncState IN (?, ?)',
      whereArgs: [SyncState.localPending.name, SyncState.syncFailed.name],
      orderBy: 'createdAt ASC',
    );
    return rows.map(SyncQueueItem.fromMap).toList();
  }

  Future<void> _enqueueInTransaction({
    required Transaction txn,
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
  }) async {
    final now = DateTime.now().toUtc();
    final item = SyncQueueItem(
      id: idService.generateId(),
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payloadJson: jsonEncode(payload),
      createdAt: now,
      updatedAt: now,
    );
    await txn.insert('sync_queue', item.toMap());
  }

  void _requireNonEmpty(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError('$field cannot be empty.');
    }
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

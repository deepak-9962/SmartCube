import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/session.dart';
import '../models/blocked_app.dart';

class DatabaseService extends ChangeNotifier {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('focus_cube.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Sessions table
    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        start_time TEXT NOT NULL,
        end_time TEXT,
        duration_minutes INTEGER NOT NULL,
        mode TEXT NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Blocked apps table
    await db.execute('''
      CREATE TABLE blocked_apps (
        package_name TEXT PRIMARY KEY,
        app_name TEXT NOT NULL,
        added_at TEXT NOT NULL
      )
    ''');

    debugPrint('Database tables created');
  }

  Future<void> init() async {
    await database;
  }

  // ========== SESSION METHODS ==========

  Future<int> startSession(Session session) async {
    final db = await database;
    final id = await db.insert('sessions', session.toMap());
    notifyListeners();
    return id;
  }

  Future<void> endSession(int id, DateTime endTime, bool completed) async {
    final db = await database;
    await db.update(
      'sessions',
      {
        'end_time': endTime.toIso8601String(),
        'completed': completed ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<List<Session>> getSessions({int? limit}) async {
    final db = await database;
    final result = await db.query(
      'sessions',
      orderBy: 'start_time DESC',
      limit: limit,
    );
    return result.map((map) => Session.fromMap(map)).toList();
  }

  Future<List<Session>> getSessionsByDate(DateTime date) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final result = await db.query(
      'sessions',
      where: 'start_time >= ? AND start_time < ?',
      whereArgs: [
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
      ],
    );
    return result.map((map) => Session.fromMap(map)).toList();
  }

  Future<Map<String, dynamic>> getTodayStats() async {
    final today = DateTime.now();
    final sessions = await getSessionsByDate(today);

    int totalMinutes = 0;
    int completedCount = 0;

    for (var session in sessions) {
      if (session.completed) {
        totalMinutes += session.durationMinutes;
        completedCount++;
      }
    }

    return {
      'total_minutes': totalMinutes,
      'completed_sessions': completedCount,
      'total_sessions': sessions.length,
    };
  }

  Future<int> getCurrentStreak() async {
    final db = await database;
    final result = await db.query(
      'sessions',
      columns: ['start_time', 'completed'],
      where: 'completed = 1',
      orderBy: 'start_time DESC',
    );

    if (result.isEmpty) return 0;

    int streak = 0;
    DateTime? lastDate;

    for (var row in result) {
      final sessionDate = DateTime.parse(row['start_time'] as String);
      final dateOnly = DateTime(sessionDate.year, sessionDate.month, sessionDate.day);

      if (lastDate == null) {
        // First session
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);
        
        // Streak only counts if last session was today or yesterday
        if (dateOnly.isAtSameMomentAs(todayDate) ||
            dateOnly.isAtSameMomentAs(todayDate.subtract(const Duration(days: 1)))) {
          streak = 1;
          lastDate = dateOnly;
        } else {
          break;
        }
      } else {
        // Check if this session is the day before the last one
        final expectedDate = lastDate.subtract(const Duration(days: 1));
        if (dateOnly.isAtSameMomentAs(expectedDate)) {
          streak++;
          lastDate = dateOnly;
        } else if (dateOnly.isAtSameMomentAs(lastDate)) {
          // Same day, don't increment streak
          continue;
        } else {
          // Gap in streak
          break;
        }
      }
    }

    return streak;
  }

  // ========== BLOCKED APPS METHODS ==========

  Future<void> addBlockedApp(BlockedApp app) async {
    final db = await database;
    await db.insert(
      'blocked_apps',
      app.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyListeners();
  }

  Future<void> removeBlockedApp(String packageName) async {
    final db = await database;
    await db.delete(
      'blocked_apps',
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
    notifyListeners();
  }

  Future<List<BlockedApp>> getBlockedApps() async {
    final db = await database;
    final result = await db.query('blocked_apps');
    return result.map((map) => BlockedApp.fromMap(map)).toList();
  }

  Future<bool> isAppBlocked(String packageName) async {
    final db = await database;
    final result = await db.query(
      'blocked_apps',
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
    return result.isNotEmpty;
  }

  Future<void> clearAllBlockedApps() async {
    final db = await database;
    await db.delete('blocked_apps');
    notifyListeners();
  }

  Future<void> clearAllSessions() async {
    final db = await database;
    await db.delete('sessions');
    notifyListeners();
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('sessions');
      await txn.delete('blocked_apps');
    });
    notifyListeners();
  }

  Future<List<Session>> getCompletedSessionsInRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final result = await db.query(
      'sessions',
      where: 'completed = 1 AND start_time >= ? AND start_time < ?',
      whereArgs: [
        start.toIso8601String(),
        end.toIso8601String(),
      ],
      orderBy: 'start_time DESC',
    );
    return result.map((map) => Session.fromMap(map)).toList();
  }

  // ========== CLEANUP ==========

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}

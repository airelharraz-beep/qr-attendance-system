import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const _databaseName = 'attendance.db';
  static const _databaseVersion = 3;
  static const attendanceTable = 'attendance';

  Database? _database;

  Future<Database> initializeDatabase() async {
    if (_database != null) {
      return _database!;
    }

    final databasesPath = await getDatabasesPath();
    final databasePath = join(databasesPath, _databaseName);

    _database = await openDatabase(
      databasePath,
      version: _databaseVersion,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $attendanceTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            employeeId TEXT NOT NULL,
            fullName TEXT NOT NULL,
            department TEXT NOT NULL,
            position TEXT NOT NULL,
            date TEXT NOT NULL,
            time TEXT NOT NULL,
            eventType TEXT NOT NULL,
            program_title TEXT NOT NULL DEFAULT ''
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.transaction((transaction) async {
            await transaction.execute(
              'ALTER TABLE $attendanceTable RENAME TO ${attendanceTable}_legacy',
            );
            await transaction.execute('''
              CREATE TABLE $attendanceTable (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                employeeId TEXT NOT NULL,
                fullName TEXT NOT NULL,
                department TEXT NOT NULL,
                position TEXT NOT NULL,
                date TEXT NOT NULL,
                time TEXT NOT NULL,
                eventType TEXT NOT NULL
              )
            ''');
            await transaction.execute('''
              INSERT INTO $attendanceTable
                (id, employeeId, fullName, department, position, date, time, eventType)
              SELECT id, employeeId, fullName, department, position, date, time, 'CHECK IN'
              FROM ${attendanceTable}_legacy
            ''');
            await transaction.execute('DROP TABLE ${attendanceTable}_legacy');
          });
        }
        if (oldVersion < 3) {
          await database.execute(
            "ALTER TABLE $attendanceTable ADD COLUMN program_title TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );

    return _database!;
  }

  Future<int> insertAttendance(Attendance attendance) async {
    final database = await initializeDatabase();
    return database.insert(attendanceTable, attendance.toMap());
  }

  Future<List<Attendance>> getAllAttendance() async {
    final database = await initializeDatabase();
    final rows = await database.query(attendanceTable, orderBy: 'id DESC');

    return rows.map(Attendance.fromMap).toList();
  }

  Future<String> nextEventType(String employeeId, String date) async {
    final database = await initializeDatabase();
    final rows = await database.query(
      attendanceTable,
      columns: ['eventType'],
      where: 'employeeId = ? AND date = ?',
      whereArgs: [employeeId, date],
      orderBy: 'id DESC',
      limit: 1,
    );

    if (rows.isEmpty || rows.first['eventType'] == 'CHECK OUT') {
      return 'CHECK IN';
    }
    return 'CHECK OUT';
  }

  Future<int> deleteAttendance(int id) async {
    final database = await initializeDatabase();
    return database.delete(attendanceTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> clearAttendanceHistory() async {
    final database = await initializeDatabase();
    return database.delete(attendanceTable);
  }
}

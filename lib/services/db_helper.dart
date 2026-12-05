import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/homework.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._init();
  static Database? _database;

  DbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('homework_reminder.db');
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
    await db.execute('''
      CREATE TABLE homeworks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        subject TEXT NOT NULL,
        dueDate TEXT NOT NULL,
        notifyDate TEXT,
        isCompleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<int> insertHomework(Homework homework) async {
    final db = await instance.database;
    return await db.insert('homeworks', homework.toMap());
  }

  Future<List<Homework>> getAllHomeworks() async {
    final db = await instance.database;
    final result = await db.query(
      'homeworks',
      orderBy: 'isCompleted ASC, dueDate ASC',
    );
    return result.map((map) => Homework.fromMap(map)).toList();
  }

  Future<int> updateHomework(Homework homework) async {
    final db = await instance.database;
    return await db.update(
      'homeworks',
      homework.toMap(),
      where: 'id = ?',
      whereArgs: [homework.id],
    );
  }

  Future<int> deleteHomework(int id) async {
    final db = await instance.database;
    return await db.delete(
      'homeworks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
  }
}
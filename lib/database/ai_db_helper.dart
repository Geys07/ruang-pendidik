import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:ruangpendidik/models/ai_models.dart';

class AiDbHelper {
  static final AiDbHelper _instance = AiDbHelper._internal();
  factory AiDbHelper() => _instance;
  AiDbHelper._internal();

  static Database? _database;
  final String _tableName = 'ai_history';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    String path = join(await getDatabasesPath(), 'ai_generator.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute(
          'CREATE TABLE $_tableName(id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT, subject TEXT, topic TEXT, created_at TEXT, json_content TEXT)',
        );
      },
    );
  }

  Future<void> insertHistory(GeneratedContent content) async {
    final db = await database;
    await db.insert(
      _tableName,
      content.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<GeneratedContent>> getHistory() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      orderBy: 'created_at DESC', // Tampilkan yang terbaru dulu
    );

    return List.generate(maps.length, (i) {
      return GeneratedContent.fromMap(maps[i]);
    });
  }
  
  Future<void> deleteHistory(int id) async {
    final db = await database;
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

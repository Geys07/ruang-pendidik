import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

/// Local persistence foundation. No network or account dependency.
class LocalStore {
  LocalStore._();
  static final instance = LocalStore._();
  static const tables = ['students','classes','subjects','schedules','attendances','assessments','journals','grading_settings','school_info','profile','photos'];
  Future<Database>? _opening;
  Future<Database> get database => _opening ??= _open();
  Future<Database> _open() async => openDatabase(
    p.join(await getDatabasesPath(), 'ruang_pendidik_local.db'),
    version: 1,
    onCreate: (db, version) async {
      await db.execute('CREATE TABLE records (collection TEXT NOT NULL, record_id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY(collection, record_id))');
      await db.execute('CREATE TABLE sequences (collection TEXT PRIMARY KEY, next_id INTEGER NOT NULL)');
    },
  );
  void _check(String table) {
    if (!tables.contains(table)) throw ArgumentError.value(table);
  }
  Future<List<Map<String,dynamic>>> read(String table) async {
    _check(table);
    final db = await database;
    final rows = await db.query('records', where: 'collection = ?', whereArgs: [table]);
    return rows.map((r) => Map<String,dynamic>.from(jsonDecode(r['payload'] as String) as Map)).toList();
  }
  Future<void> put(String table, String id, Map<String,dynamic> data) async {
    _check(table);
    final db = await database;
    await db.insert('records', {'collection':table,'record_id':id,'payload':jsonEncode(data)}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<void> remove(String table, String id) async {
    _check(table);
    final db = await database;
    await db.delete('records', where:'collection = ? AND record_id = ?', whereArgs:[table,id]);
  }
  Future<int> nextId(String table) async {
    _check(table);
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query('sequences', where:'collection = ?', whereArgs:[table]);
      final id = rows.isEmpty ? 1 : rows.first['next_id'] as int;
      await txn.insert('sequences', {'collection':table,'next_id':id+1}, conflictAlgorithm:ConflictAlgorithm.replace);
      return id;
    });
  }
}

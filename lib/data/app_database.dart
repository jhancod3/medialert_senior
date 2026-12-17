import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base de datos local de MediAlert Senior.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const fileName = 'medialert_senior.db';
  static const version = 3;

  Database? _database;

  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;

    final path = p.join(await getDatabasesPath(), fileName);
    final opened = await openDatabase(
      path,
      version: version,
      onCreate: _create,
      onUpgrade: _upgrade,
    );
    _database = opened;
    return opened;
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE citas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        especialidad TEXT NOT NULL,
        lugar TEXT NOT NULL,
        fecha_hora INTEGER NOT NULL,
        notas TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE medicinas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        dosis TEXT NOT NULL,
        horarios TEXT NOT NULL,
        fecha_inicio INTEGER,
        fecha_fin INTEGER NOT NULL,
        indicado_por TEXT NOT NULL DEFAULT '',
        foto_path TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tomas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicina_id INTEGER,
        medicina_nombre TEXT NOT NULL,
        medicina_dosis TEXT NOT NULL,
        fecha TEXT NOT NULL,
        hora TEXT NOT NULL,
        estado TEXT NOT NULL,
        registrada_en INTEGER,
        pospuesta_hasta INTEGER,
        foto_path TEXT,
        UNIQUE(medicina_id, fecha, hora)
      )
    ''');

    await db.execute('CREATE INDEX idx_tomas_fecha ON tomas(fecha)');
    await db.execute('CREATE INDEX idx_citas_fecha ON citas(fecha_hora)');

    await db.execute('''
      CREATE TABLE app_meta (
        clave TEXT PRIMARY KEY,
        valor TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE medicinas ADD COLUMN foto_path TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE tomas ADD COLUMN foto_path TEXT');
      } catch (_) {}
    }
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE medicinas ADD COLUMN fecha_inicio INTEGER');
      } catch (_) {}
    }
  }

  /// Se usa en pruebas y al cerrar la aplicación.
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

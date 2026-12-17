import 'package:sqflite/sqflite.dart';

import '../core/utils/formatters.dart';
import 'app_database.dart';
import 'models.dart';

/// Operaciones de datos que usa la aplicación.
///
/// La interfaz permite cambiar la base de datos (por ejemplo a la nube) sin
/// tocar las pantallas.
abstract class MediRepository {
  Future<void> seedIfEmpty();

  Future<List<Cita>> getCitas();
  Future<void> addCita(Cita cita);
  Future<void> updateCita(Cita cita);
  Future<void> deleteCita(int id);

  Future<List<Medicina>> getMedicinas();
  Future<void> addMedicina(Medicina medicina);
  Future<void> updateMedicina(Medicina medicina);
  Future<void> deleteMedicina(int id);

  Future<List<Toma>> getTomasForDay(DateTime day);
  Future<List<Toma>> ensureTomasForDay(DateTime day);
  Future<List<Toma>> getHistorial({int days = 14});
  Future<void> setTomaEstado(int id, TomaEstado estado);
  Future<void> posponerToma(int id, DateTime hasta);

  Future<void> clearAll();
}

/// Implementación local con SQLite.
class SqliteMediRepository implements MediRepository {
  SqliteMediRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<Database> get _db => _database.database;

  @override
  Future<List<Cita>> getCitas() async {
    final db = await _db;
    final rows = await db.query('citas', orderBy: 'fecha_hora ASC');
    return rows.map(Cita.fromMap).toList();
  }

  @override
  Future<void> addCita(Cita cita) async {
    final db = await _db;
    await db.insert('citas', cita.toMap());
  }

  @override
  Future<void> updateCita(Cita cita) async {
    final db = await _db;
    await db.update(
      'citas',
      cita.toMap(),
      where: 'id = ?',
      whereArgs: [cita.id],
    );
  }

  @override
  Future<void> deleteCita(int id) async {
    final db = await _db;
    await db.delete('citas', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<Medicina>> getMedicinas() async {
    final db = await _db;
    final rows = await db.query('medicinas');
    final medicinas = rows.map(Medicina.fromMap).toList()
      ..sort((a, b) {
        if (a.activa != b.activa) return a.activa ? -1 : 1;
        final byDate = a.fechaFin.compareTo(b.fechaFin);
        if (byDate != 0) return byDate;
        return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      });
    return medicinas;
  }

  @override
  Future<void> addMedicina(Medicina medicina) async {
    final db = await _db;
    await db.insert('medicinas', medicina.toMap());
  }

  @override
  Future<void> updateMedicina(Medicina medicina) async {
    final db = await _db;
    final today = AppFormat.dayOnly(DateTime.now());
    final todayKey = AppFormat.dateKey(today);

    await db.transaction((txn) async {
      await txn.update(
        'medicinas',
        medicina.toMap(),
        where: 'id = ?',
        whereArgs: [medicina.id],
      );

      // Las tomas de hoy que siguen en la nueva programación conservan su
      // estado; las que ya no corresponden se eliminan.
      final pendientes = await txn.query(
        'tomas',
        columns: ['id', 'hora'],
        where: 'medicina_id = ? AND estado = ? AND fecha = ?',
        whereArgs: [medicina.id, TomaEstado.pendiente.name, todayKey],
      );

      for (final row in pendientes) {
        final hora = row['hora'] as String? ?? '';
        final id = row['id'];
        if (medicina.horarios.contains(hora)) {
          await txn.update(
            'tomas',
            {
              'medicina_nombre': medicina.nombre,
              'medicina_dosis': medicina.dosis,
            },
            where: 'id = ?',
            whereArgs: [id],
          );
        } else {
          await txn.delete('tomas', where: 'id = ?', whereArgs: [id]);
        }
      }
    });

    await ensureTomasForDay(today);
  }

  @override
  Future<void> deleteMedicina(int id) async {
    final db = await _db;
    final todayKey = AppFormat.dateKey(DateTime.now());

    await db.transaction((txn) async {
      // Las tomas pendientes de hoy o de días futuros dejan de existir.
      await txn.delete(
        'tomas',
        where: 'medicina_id = ? AND estado = ? AND fecha >= ?',
        whereArgs: [id, TomaEstado.pendiente.name, todayKey],
      );
      // El historial se conserva: se guarda el nombre y la dosis de cada toma.
      await txn.update(
        'tomas',
        {'medicina_id': null},
        where: 'medicina_id = ?',
        whereArgs: [id],
      );
      await txn.delete('medicinas', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<List<Toma>> getTomasForDay(DateTime day) async {
    final db = await _db;
    final rows = await db.query(
      'tomas',
      where: 'fecha = ?',
      whereArgs: [AppFormat.dateKey(day)],
      orderBy: 'hora ASC',
    );
    return rows.map(Toma.fromMap).toList();
  }

  @override
  Future<List<Toma>> ensureTomasForDay(DateTime day) async {
    final db = await _db;
    final target = AppFormat.dayOnly(day);
    final dayKey = AppFormat.dateKey(target);

    final rows = await db.query(
      'medicinas',
      where: 'fecha_fin >= ?',
      whereArgs: [target.millisecondsSinceEpoch],
    );
    final medicinas = rows.map(Medicina.fromMap).toList();

    await db.transaction((txn) async {
      for (final medicina in medicinas) {
        for (final hora in medicina.horarios) {
          final existing = await txn.query(
            'tomas',
            columns: ['id'],
            where: 'medicina_id = ? AND fecha = ? AND hora = ?',
            whereArgs: [medicina.id, dayKey, hora],
            limit: 1,
          );
          if (existing.isNotEmpty) continue;

          await txn.insert('tomas', {
            'medicina_id': medicina.id,
            'medicina_nombre': medicina.nombre,
            'medicina_dosis': medicina.dosis,
            'fecha': dayKey,
            'hora': hora,
            'estado': TomaEstado.pendiente.name,
            'foto_path': medicina.fotoPath,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });

    return getTomasForDay(target);
  }

  @override
  Future<List<Toma>> getHistorial({int days = 14}) async {
    final db = await _db;
    final total = days < 1 ? 1 : days;
    final today = AppFormat.dayOnly(DateTime.now());
    final from = AppFormat.dateKey(today.subtract(Duration(days: total - 1)));

    final rows = await db.query(
      'tomas',
      where: 'fecha >= ? AND fecha <= ?',
      whereArgs: [from, AppFormat.dateKey(today)],
      orderBy: 'fecha DESC, hora DESC',
    );
    return rows.map(Toma.fromMap).toList();
  }

  @override
  Future<void> setTomaEstado(int id, TomaEstado estado) async {
    final db = await _db;
    await db.update(
      'tomas',
      {
        'estado': estado.name,
        'registrada_en': estado == TomaEstado.pendiente
            ? null
            : DateTime.now().millisecondsSinceEpoch,
        'pospuesta_hasta': null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> posponerToma(int id, DateTime hasta) async {
    final db = await _db;
    await db.update(
      'tomas',
      {
        'estado': TomaEstado.pendiente.name,
        'registrada_en': null,
        'pospuesta_hasta': hasta.millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> clearAll() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('tomas');
      await txn.delete('medicinas');
      await txn.delete('citas');
    });
  }

  @override
  Future<void> seedIfEmpty() async {
    final db = await _db;
    final seeded = await db.query(
      'app_meta',
      where: 'clave = ?',
      whereArgs: ['seed_v1'],
      limit: 1,
    );
    if (seeded.isNotEmpty) return;

    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM medicinas'),
        ) ??
        0;

    if (count == 0) {
      await _seedDemoData(db);
    }

    await db.insert('app_meta', {
      'clave': 'seed_v1',
      'valor': '1',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Datos de ejemplo ficticios para que la primera apertura no esté vacía.
  /// El usuario puede borrarlos desde Ajustes.
  Future<void> _seedDemoData(Database db) async {
    final today = AppFormat.dayOnly(DateTime.now());

    DateTime dateAt(int dayOffset, int hour, int minute) {
      final date = today.add(Duration(days: dayOffset));
      return DateTime(date.year, date.month, date.day, hour, minute);
    }

    final citas = [
      Cita(
        especialidad: 'Cardiología',
        lugar: 'C.S. Wanchaq',
        fechaHora: dateAt(4, 10, 0),
      ),
      Cita(
        especialidad: 'Control de presión',
        lugar: 'CIAM Cusco',
        fechaHora: dateAt(13, 9, 30),
      ),
      Cita(
        especialidad: 'Medicina general',
        lugar: 'EsSalud Adolfo Guevara Velasco',
        fechaHora: dateAt(-10, 11, 0),
      ),
    ];
    for (final cita in citas) {
      await db.insert('citas', cita.toMap());
    }

    final medicinas = [
      Medicina(
        nombre: 'Losartán 50 mg',
        dosis: '1 tableta',
        horarios: const ['08:00'],
        fechaFin: today.add(const Duration(days: 12)),
        indicadoPor: 'Dr. Vargas',
      ),
      Medicina(
        nombre: 'Metformina 850 mg',
        dosis: '1 tableta',
        horarios: const ['07:00', '19:00'],
        fechaFin: today.add(const Duration(days: 6)),
        indicadoPor: 'Dra. Núñez',
      ),
      Medicina(
        nombre: 'Vitamina D',
        dosis: '2 gotas',
        horarios: const ['13:00'],
        fechaFin: today.add(const Duration(days: 3)),
        indicadoPor: 'Dra. Núñez',
      ),
    ];

    final inserted = <Medicina>[];
    for (final medicina in medicinas) {
      final id = await db.insert('medicinas', medicina.toMap());
      inserted.add(medicina.copyWith(id: id));
    }

    // Historial de los últimos tres días, con algunas tomas omitidas.
    for (var offset = 1; offset <= 3; offset++) {
      final day = today.subtract(Duration(days: offset));
      final dayKey = AppFormat.dateKey(day);
      for (final medicina in inserted) {
        for (final hora in medicina.horarios) {
          var estado = TomaEstado.tomada;
          if (offset == 2 && hora == medicina.horarios.last) {
            estado = TomaEstado.omitida;
          }
          if (offset == 3 && hora == medicina.horarios.first) {
            estado = TomaEstado.omitida;
          }

          final time = AppFormat.timeFromKey(hora);
          final registrada = DateTime(
            day.year,
            day.month,
            day.day,
            time.hour,
            time.minute + 3,
          );
          await db.insert('tomas', {
            'medicina_id': medicina.id,
            'medicina_nombre': medicina.nombre,
            'medicina_dosis': medicina.dosis,
            'fecha': dayKey,
            'hora': hora,
            'estado': estado.name,
            'registrada_en': registrada.millisecondsSinceEpoch,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    }
  }
}

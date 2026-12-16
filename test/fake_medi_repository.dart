import 'package:medialert_senior/core/utils/formatters.dart';
import 'package:medialert_senior/data/medi_repository.dart';
import 'package:medialert_senior/data/models.dart';

/// Repositorio en memoria para las pruebas de widgets.
class FakeMediRepository implements MediRepository {
  final citas = <Cita>[];
  final medicinas = <Medicina>[];
  final tomas = <Toma>[];

  int _nextId = 1;

  @override
  Future<void> seedIfEmpty() async {}

  @override
  Future<List<Cita>> getCitas() async => [...citas];

  @override
  Future<void> addCita(Cita cita) async {
    citas.add(cita.copyWith(id: _nextId++));
  }

  @override
  Future<void> updateCita(Cita cita) async {
    final index = citas.indexWhere((item) => item.id == cita.id);
    if (index >= 0) citas[index] = cita;
  }

  @override
  Future<void> deleteCita(int id) async {
    citas.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<Medicina>> getMedicinas() async {
    final values = [...medicinas]
      ..sort((a, b) {
        if (a.activa != b.activa) return a.activa ? -1 : 1;
        return a.fechaFin.compareTo(b.fechaFin);
      });
    return values;
  }

  @override
  Future<void> addMedicina(Medicina medicina) async {
    medicinas.add(medicina.copyWith(id: _nextId++));
  }

  @override
  Future<void> updateMedicina(Medicina medicina) async {
    final index = medicinas.indexWhere((item) => item.id == medicina.id);
    if (index >= 0) medicinas[index] = medicina;
    await ensureTomasForDay(DateTime.now());
  }

  @override
  Future<void> deleteMedicina(int id) async {
    final today = AppFormat.dateKey(DateTime.now());
    tomas.removeWhere(
      (toma) =>
          toma.medicinaId == id &&
          toma.estado == TomaEstado.pendiente &&
          AppFormat.dateKey(toma.fecha).compareTo(today) >= 0,
    );
    medicinas.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<Toma>> getTomasForDay(DateTime day) async {
    final key = AppFormat.dateKey(day);
    final values =
        tomas.where((toma) => AppFormat.dateKey(toma.fecha) == key).toList()
          ..sort((a, b) => a.hora.compareTo(b.hora));
    return values;
  }

  @override
  Future<List<Toma>> ensureTomasForDay(DateTime day) async {
    final key = AppFormat.dateKey(day);
    for (final medicina in medicinas.where((item) => item.activa)) {
      for (final hora in medicina.horarios) {
        final exists = tomas.any(
          (toma) =>
              toma.medicinaId == medicina.id &&
              AppFormat.dateKey(toma.fecha) == key &&
              toma.hora == hora,
        );
        if (exists) continue;
        tomas.add(
          Toma(
            id: _nextId++,
            medicinaId: medicina.id,
            medicinaNombre: medicina.nombre,
            medicinaDosis: medicina.dosis,
            fecha: AppFormat.dayOnly(day),
            hora: hora,
            estado: TomaEstado.pendiente,
          ),
        );
      }
    }
    return getTomasForDay(day);
  }

  @override
  Future<List<Toma>> getHistorial({int days = 14}) async {
    final total = days < 1 ? 1 : days;
    final today = AppFormat.dayOnly(DateTime.now());
    final from = AppFormat.dateKey(today.subtract(Duration(days: total - 1)));
    final to = AppFormat.dateKey(today);
    final values =
        tomas.where((toma) {
          final key = AppFormat.dateKey(toma.fecha);
          return key.compareTo(from) >= 0 && key.compareTo(to) <= 0;
        }).toList()..sort((a, b) {
          final byDate = AppFormat.dateKey(b.fecha)
              .compareTo(AppFormat.dateKey(a.fecha));
          if (byDate != 0) return byDate;
          return b.hora.compareTo(a.hora);
        });
    return values;
  }

  @override
  Future<void> setTomaEstado(int id, TomaEstado estado) async {
    final index = tomas.indexWhere((toma) => toma.id == id);
    if (index < 0) return;
    tomas[index] = tomas[index].copyWith(
      estado: estado,
      registradaEn: estado == TomaEstado.pendiente ? null : DateTime.now(),
      clearPospuestaHasta: true,
    );
  }

  @override
  Future<void> posponerToma(int id, DateTime hasta) async {
    final index = tomas.indexWhere((toma) => toma.id == id);
    if (index < 0) return;
    tomas[index] = tomas[index].copyWith(pospuestaHasta: hasta);
  }

  @override
  Future<void> clearAll() async {
    citas.clear();
    medicinas.clear();
    tomas.clear();
  }
}

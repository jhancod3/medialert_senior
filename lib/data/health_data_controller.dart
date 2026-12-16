import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/formatters.dart';
import 'medi_repository.dart';
import 'models.dart';

/// La app usa una sola instancia del repositorio local.
final mediRepositoryProvider = Provider<MediRepository>(
  (ref) => SqliteMediRepository(),
);

/// Todo lo que las pantallas necesitan mostrar, ya calculado.
class HealthSnapshot {
  const HealthSnapshot({
    required this.citas,
    required this.medicinas,
    required this.tomasHoy,
    required this.historial,
  });

  final List<Cita> citas;
  final List<Medicina> medicinas;
  final List<Toma> tomasHoy;
  final List<Toma> historial;

  List<Cita> get citasProximas {
    final values = citas.where((cita) => !cita.pasada).toList()
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return values;
  }

  List<Cita> get citasPasadas {
    final values = citas.where((cita) => cita.pasada).toList()
      ..sort((a, b) => b.fechaHora.compareTo(a.fechaHora));
    return values;
  }

  Cita? get proximaCita => citasProximas.isEmpty ? null : citasProximas.first;

  List<Medicina> get medicinasActivas =>
      medicinas.where((medicina) => medicina.activa).toList();

  int get tratamientosActivos => medicinasActivas.length;

  List<Toma> get tomasPendientesHoy =>
      tomasHoy.where((toma) => toma.pendiente).toList()
        ..sort((a, b) => a.hora.compareTo(b.hora));

  Toma? get proximaToma {
    final pendientes = tomasPendientesHoy;
    return pendientes.isEmpty ? null : pendientes.first;
  }

  int get tomasTomadas =>
      historial.where((toma) => toma.estado == TomaEstado.tomada).length;

  int get tomasOmitidas =>
      historial.where((toma) => toma.estado == TomaEstado.omitida).length;

  int get tomasPendientes =>
      historial.where((toma) => toma.estado == TomaEstado.pendiente).length;

  /// Porcentaje de tomas cumplidas, sin contar las que aún están pendientes.
  int? get adherencia {
    final registradas = tomasTomadas + tomasOmitidas;
    if (registradas == 0) return null;
    return ((tomasTomadas / registradas) * 100).round();
  }

  /// Tomas agrupadas por día, de la más reciente a la más antigua.
  Map<DateTime, List<Toma>> get historialPorDia {
    final days = <DateTime, List<Toma>>{};
    for (final toma in historial) {
      final day = AppFormat.dayOnly(toma.fecha);
      days.putIfAbsent(day, () => []).add(toma);
    }
    for (final tomas in days.values) {
      tomas.sort((a, b) => a.hora.compareTo(b.hora));
    }
    final ordered = days.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final day in ordered) day: days[day]!};
  }
}

final healthDataProvider =
    AsyncNotifierProvider<HealthDataController, HealthSnapshot>(
      HealthDataController.new,
    );

class HealthDataController extends AsyncNotifier<HealthSnapshot> {
  MediRepository get _repo => ref.read(mediRepositoryProvider);

  @override
  Future<HealthSnapshot> build() async {
    await _repo.seedIfEmpty();
    return _load();
  }

  Future<HealthSnapshot> _load() async {
    final now = DateTime.now();
    final tomasHoy = await _repo.ensureTomasForDay(now);
    final citas = await _repo.getCitas();
    final medicinas = await _repo.getMedicinas();
    final historial = await _repo.getHistorial(days: 14);
    return HealthSnapshot(
      citas: citas,
      medicinas: medicinas,
      tomasHoy: tomasHoy,
      historial: historial,
    );
  }

  Future<void> _refresh() async {
    state = AsyncData(await _load());
  }

  Future<void> addCita(Cita cita) async {
    await _repo.addCita(cita);
    await _refresh();
  }

  Future<void> updateCita(Cita cita) async {
    await _repo.updateCita(cita);
    await _refresh();
  }

  Future<void> deleteCita(int id) async {
    await _repo.deleteCita(id);
    await _refresh();
  }

  Future<void> addMedicina(Medicina medicina) async {
    await _repo.addMedicina(medicina);
    await _refresh();
  }

  Future<void> updateMedicina(Medicina medicina) async {
    await _repo.updateMedicina(medicina);
    await _refresh();
  }

  Future<void> deleteMedicina(int id) async {
    await _repo.deleteMedicina(id);
    await _refresh();
  }

  Future<void> marcarTomada(int id) async {
    await _repo.setTomaEstado(id, TomaEstado.tomada);
    await _refresh();
  }

  Future<void> omitirToma(int id) async {
    await _repo.setTomaEstado(id, TomaEstado.omitida);
    await _refresh();
  }

  Future<void> posponerToma(int id) async {
    await _repo.posponerToma(
      id,
      DateTime.now().add(const Duration(minutes: 10)),
    );
    await _refresh();
  }

  Future<void> clearAll() async {
    await _repo.clearAll();
    await _refresh();
  }
}

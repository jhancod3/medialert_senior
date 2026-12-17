import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';

/// Estados de una toma (RF18).
enum TomaEstado { tomada, pendiente, omitida }

TomaEstado tomaEstadoFromDb(Object? value) {
  return TomaEstado.values.firstWhere(
    (estado) => estado.name == value,
    orElse: () => TomaEstado.pendiente,
  );
}

/// Una toma concreta de una medicina, en un día y a una hora.
class Toma {
  const Toma({
    this.id = 0,
    this.medicinaId,
    required this.medicinaNombre,
    required this.medicinaDosis,
    required this.fecha,
    required this.hora,
    required this.estado,
    this.registradaEn,
    this.pospuestaHasta,
    this.fotoPath,
  });

  final int id;
  final int? medicinaId;
  final String medicinaNombre;
  final String medicinaDosis;
  final DateTime fecha;

  /// Hora en formato de 24 horas, «HH:mm».
  final String hora;
  final TomaEstado estado;
  final DateTime? registradaEn;
  final DateTime? pospuestaHasta;
  final String? fotoPath;

  bool get pendiente => estado == TomaEstado.pendiente;

  bool get estaPospuesta =>
      pendiente &&
      pospuestaHasta != null &&
      pospuestaHasta!.isAfter(DateTime.now());

  String get horaLabel => AppFormat.time12FromKey(hora);

  DateTime get fechaHora {
    final parts = hora.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    return DateTime(fecha.year, fecha.month, fecha.day, h, m);
  }

  String get fechaLabel => AppFormat.dateLong(fecha);

  Toma copyWith({
    int? id,
    int? medicinaId,
    String? medicinaNombre,
    String? medicinaDosis,
    DateTime? fecha,
    String? hora,
    TomaEstado? estado,
    DateTime? registradaEn,
    DateTime? pospuestaHasta,
    String? fotoPath,
    bool clearRegistradaEn = false,
    bool clearPospuestaHasta = false,
  }) {
    return Toma(
      id: id ?? this.id,
      medicinaId: medicinaId ?? this.medicinaId,
      medicinaNombre: medicinaNombre ?? this.medicinaNombre,
      medicinaDosis: medicinaDosis ?? this.medicinaDosis,
      fecha: fecha ?? this.fecha,
      hora: hora ?? this.hora,
      estado: estado ?? this.estado,
      registradaEn: clearRegistradaEn
          ? null
          : (registradaEn ?? this.registradaEn),
      pospuestaHasta: clearPospuestaHasta
          ? null
          : (pospuestaHasta ?? this.pospuestaHasta),
      fotoPath: fotoPath ?? this.fotoPath,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'medicina_id': medicinaId,
      'medicina_nombre': medicinaNombre,
      'medicina_dosis': medicinaDosis,
      'fecha': AppFormat.dateKey(fecha),
      'hora': hora,
      'estado': estado.name,
      'registrada_en': registradaEn?.millisecondsSinceEpoch,
      'pospuesta_hasta': pospuestaHasta?.millisecondsSinceEpoch,
      'foto_path': fotoPath,
    };
  }

  factory Toma.fromMap(Map<String, Object?> map) {
    return Toma(
      id: (map['id'] as num?)?.toInt() ?? 0,
      medicinaId: (map['medicina_id'] as num?)?.toInt(),
      medicinaNombre: map['medicina_nombre'] as String? ?? '',
      medicinaDosis: map['medicina_dosis'] as String? ?? '',
      fecha: AppFormat.dateFromKey(map['fecha'] as String? ?? ''),
      hora: map['hora'] as String? ?? '08:00',
      estado: tomaEstadoFromDb(map['estado']),
      registradaEn: (map['registrada_en'] as num?) != null
          ? DateTime.fromMillisecondsSinceEpoch((map['registrada_en'] as num).toInt())
          : null,
      pospuestaHasta: (map['pospuesta_hasta'] as num?) != null
          ? DateTime.fromMillisecondsSinceEpoch((map['pospuesta_hasta'] as num).toInt())
          : null,
      fotoPath: map['foto_path'] as String?,
    );
  }
}

/// Una cita médica.
class Cita {
  const Cita({
    this.id = 0,
    required this.especialidad,
    required this.lugar,
    required this.fechaHora,
    this.notas = '',
  });

  final int id;
  final String especialidad;
  final String lugar;
  final DateTime fechaHora;
  final String notas;

  bool get pasada => fechaHora.isBefore(DateTime.now());

  String get fechaLabel => AppFormat.dateLong(fechaHora);

  String get horaLabel => AppFormat.time12(TimeOfDay.fromDateTime(fechaHora));

  Cita copyWith({
    int? id,
    String? especialidad,
    String? lugar,
    DateTime? fechaHora,
    String? notas,
  }) {
    return Cita(
      id: id ?? this.id,
      especialidad: especialidad ?? this.especialidad,
      lugar: lugar ?? this.lugar,
      fechaHora: fechaHora ?? this.fechaHora,
      notas: notas ?? this.notas,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'especialidad': especialidad,
      'lugar': lugar,
      'fecha_hora': fechaHora.millisecondsSinceEpoch,
      'notas': notas,
    };
  }

  factory Cita.fromMap(Map<String, Object?> map) {
    final millis = (map['fecha_hora'] as num?)?.toInt() ?? 0;
    return Cita(
      id: (map['id'] as num?)?.toInt() ?? 0,
      especialidad: map['especialidad'] as String? ?? '',
      lugar: map['lugar'] as String? ?? '',
      fechaHora: DateTime.fromMillisecondsSinceEpoch(millis),
      notas: map['notas'] as String? ?? '',
    );
  }
}

/// Un tratamiento activo o terminado.
class Medicina {
  Medicina({
    this.id = 0,
    required this.nombre,
    required this.dosis,
    required this.horarios,
    DateTime? fechaInicio,
    required this.fechaFin,
    this.indicadoPor = '',
    this.fotoPath,
  }) : fechaInicio = fechaInicio ?? DateTime.now();

  final int id;
  final String nombre;
  final String dosis;

  /// Horarios en formato de 24 horas, «HH:mm».
  final List<String> horarios;

  /// Fecha de inicio del tratamiento (RF09).
  final DateTime fechaInicio;

  /// Último día en que corresponde tomar la medicina.
  final DateTime fechaFin;
  final String indicadoPor;
  final String? fotoPath;

  bool get activa =>
      !AppFormat.dayOnly(fechaFin).isBefore(AppFormat.dayOnly(DateTime.now()));

  int get diasRestantes =>
      AppFormat.dayOnly(fechaFin)
          .difference(AppFormat.dayOnly(DateTime.now()))
          .inDays;

  String get horariosLabel => AppFormat.scheduleLabel(horarios);

  String get fechaInicioLabel => AppFormat.dateLong(fechaInicio);

  String get fechaFinLabel => AppFormat.dateLong(fechaFin);

  String get estadoLabel {
    final dias = diasRestantes;
    if (dias < 0) return 'Terminado';
    if (dias == 0) return 'Último día';
    if (dias == 1) return 'Queda 1 día';
    return 'Quedan $dias días';
  }

  Medicina copyWith({
    int? id,
    String? nombre,
    String? dosis,
    List<String>? horarios,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    String? indicadoPor,
    String? fotoPath,
  }) {
    return Medicina(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      dosis: dosis ?? this.dosis,
      horarios: horarios ?? this.horarios,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      indicadoPor: indicadoPor ?? this.indicadoPor,
      fotoPath: fotoPath ?? this.fotoPath,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'nombre': nombre,
      'dosis': dosis,
      'horarios': horarios.join(','),
      'fecha_inicio': fechaInicio.millisecondsSinceEpoch,
      'fecha_fin': fechaFin.millisecondsSinceEpoch,
      'indicado_por': indicadoPor,
      'foto_path': fotoPath,
    };
  }

  factory Medicina.fromMap(Map<String, Object?> map) {
    final millisFin = (map['fecha_fin'] as num?)?.toInt() ?? 0;
    final millisInicio = (map['fecha_inicio'] as num?)?.toInt() ?? millisFin;
    final horarios = (map['horarios'] as String? ?? '')
        .split(',')
        .where((hora) => hora.trim().isNotEmpty)
        .map((hora) => hora.trim())
        .toList();
    return Medicina(
      id: (map['id'] as num?)?.toInt() ?? 0,
      nombre: map['nombre'] as String? ?? '',
      dosis: map['dosis'] as String? ?? '',
      horarios: horarios,
      fechaInicio: millisInicio > 0
          ? DateTime.fromMillisecondsSinceEpoch(millisInicio)
          : DateTime.now(),
      fechaFin: millisFin > 0
          ? DateTime.fromMillisecondsSinceEpoch(millisFin)
          : DateTime.now(),
      indicadoPor: map['indicado_por'] as String? ?? '',
      fotoPath: map['foto_path'] as String?,
    );
  }
}

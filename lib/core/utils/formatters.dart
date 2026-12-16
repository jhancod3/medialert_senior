import 'package:material_ui/material_ui.dart';

/// Formatos de fecha y hora en español.
///
/// Se escriben a mano para que la app no dependa de datos de idioma externos
/// y siga funcionando sin internet (RNF26).
class AppFormat {
  const AppFormat._();

  static const _weekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  static const _months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  /// Quita la hora y deja solo el día.
  static DateTime dayOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// «Martes 8 de diciembre».
  static String dateLong(DateTime value) =>
      '${_weekdays[value.weekday - 1]} ${value.day} de ${_months[value.month - 1]}';

  /// «Martes 8 de diciembre de 2026».
  static String dateLongWithYear(DateTime value) =>
      '${dateLong(value)} de ${value.year}';

  /// Día relativo para el historial: «Hoy», «Ayer» o la fecha completa.
  static String relativeDay(DateTime value, {DateTime? now}) {
    final today = dayOnly(now ?? DateTime.now());
    final difference = dayOnly(value).difference(today).inDays;
    return switch (difference) {
      0 => 'Hoy',
      -1 => 'Ayer',
      1 => 'Mañana',
      _ => dateLong(value),
    };
  }

  /// Hora en formato de 12 horas: «8:00 a. m.».
  static String time12(TimeOfDay value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour < 12 ? 'a. m.' : 'p. m.';
    return '$hour:$minute $suffix';
  }

  /// Hora de 12 horas a partir de una clave «HH:mm».
  static String time12FromKey(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    return time12(TimeOfDay(hour: hour, minute: minute));
  }

  /// Clave de 24 horas «HH:mm» para guardar en la base de datos.
  static String timeKey(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  /// Convierte una clave «HH:mm» en [TimeOfDay].
  static TimeOfDay timeFromKey(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 8, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  /// Clave de fecha «AAAA-MM-DD» para guardar en la base de datos.
  static String dateKey(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Convierte una clave «AAAA-MM-DD» en fecha local.
  static DateTime dateFromKey(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return dayOnly(DateTime.now());
    return DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? DateTime.now().month,
      int.tryParse(parts[2]) ?? DateTime.now().day,
    );
  }

  /// Une una lista en lenguaje natural: «8:00 a. m. y 7:00 p. m.».
  static String joinNatural(List<String> values) {
    if (values.isEmpty) return '';
    if (values.length == 1) return values.first;
    if (values.length == 2) return '${values.first} y ${values.last}';
    return '${values.take(values.length - 1).join(', ')} y ${values.last}';
  }

  /// Horarios de una medicina en texto legible.
  static String scheduleLabel(List<String> horarios) {
    final ordered = [...horarios]..sort();
    return joinNatural(ordered.map(time12FromKey).toList());
  }
}

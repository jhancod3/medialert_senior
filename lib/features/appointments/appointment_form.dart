import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import '../../data/models.dart';
import '../shared/form_sheet.dart';

/// Abre el formulario de cita. Devuelve `true` si se guardó o eliminó.
Future<bool?> showAppointmentForm(BuildContext context, {Cita? cita}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AppointmentFormSheet(cita: cita),
  );
}

class AppointmentFormSheet extends ConsumerStatefulWidget {
  const AppointmentFormSheet({super.key, this.cita});

  final Cita? cita;

  @override
  ConsumerState<AppointmentFormSheet> createState() =>
      _AppointmentFormSheetState();
}

class _AppointmentFormSheetState extends ConsumerState<AppointmentFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _especialidad;
  late final TextEditingController _lugar;
  late final TextEditingController _fecha;
  late final TextEditingController _hora;
  late final TextEditingController _notas;

  DateTime? _fechaValue;
  TimeOfDay? _horaValue;
  bool _saving = false;

  bool get _editing => widget.cita != null;

  @override
  void initState() {
    super.initState();
    final cita = widget.cita;
    _especialidad = TextEditingController(text: cita?.especialidad ?? '');
    _lugar = TextEditingController(text: cita?.lugar ?? '');
    _notas = TextEditingController(text: cita?.notas ?? '');
    _fechaValue = cita == null ? null : AppFormat.dayOnly(cita.fechaHora);
    _horaValue = cita == null ? null : TimeOfDay.fromDateTime(cita.fechaHora);
    _fecha = TextEditingController(
      text: _fechaValue == null ? '' : AppFormat.dateLong(_fechaValue!),
    );
    _hora = TextEditingController(
      text: _horaValue == null ? '' : AppFormat.time12(_horaValue!),
    );
  }

  @override
  void dispose() {
    _especialidad.dispose();
    _lugar.dispose();
    _fecha.dispose();
    _hora.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = AppFormat.dayOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaValue ?? today,
      firstDate: today.subtract(const Duration(days: 730)),
      lastDate: today.add(const Duration(days: 1095)),
      helpText: 'Elija la fecha de la cita',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      fieldLabelText: 'Fecha',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _fechaValue = picked;
      _fecha.text = AppFormat.dateLong(picked);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _horaValue ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Elija la hora de la cita',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minutos',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _horaValue = picked;
      _hora.text = AppFormat.time12(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final fecha = _fechaValue;
    final hora = _horaValue;
    if (fecha == null || hora == null) {
      _showMessage('Complete la fecha y la hora de la cita.');
      return;
    }

    setState(() => _saving = true);
    final cita = Cita(
      id: widget.cita?.id ?? 0,
      especialidad: _especialidad.text.trim(),
      lugar: _lugar.text.trim(),
      fechaHora: DateTime(
        fecha.year,
        fecha.month,
        fecha.day,
        hora.hour,
        hora.minute,
      ),
      notas: _notas.text.trim(),
    );

    try {
      final controller = ref.read(healthDataProvider.notifier);
      if (_editing) {
        await controller.updateCita(cita);
      } else {
        await controller.addCita(cita);
      }
      if (!mounted) return;
      _showMessage(_editing ? 'Cita actualizada.' : 'Cita guardada.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('No se pudo guardar la cita. Intente otra vez.');
    }
  }

  Future<void> _delete() async {
    final cita = widget.cita;
    if (cita == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar esta cita?'),
        content: Text(
          'Se borrará «${cita.especialidad}» del día '
          '${cita.fechaLabel}. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await ref.read(healthDataProvider.notifier).deleteCita(cita.id);
      if (!mounted) return;
      _showMessage('Cita eliminada.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('No se pudo eliminar la cita. Intente otra vez.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: _editing ? 'Editar cita' : 'Nueva cita',
      subtitle: _editing
          ? 'Cambie lo que necesite y guarde.'
          : 'Complete los datos de su cita médica.',
      onClose: () => Navigator.of(context).pop(),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _especialidad,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Especialidad',
                  hintText: 'Ejemplo: Cardiología',
                  prefixIcon: Icon(Icons.medical_services_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Escriba la especialidad';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _lugar,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Lugar',
                  hintText: 'Ejemplo: C.S. Wanchaq',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Escriba el lugar de la cita';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _fecha,
                readOnly: true,
                onTap: _saving ? null : _pickDate,
                decoration: const InputDecoration(
                  labelText: 'Fecha',
                  hintText: 'Toque para elegir',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  suffixIcon: Icon(Icons.chevron_right),
                ),
                validator: (_) =>
                    _fechaValue == null ? 'Elija la fecha de la cita' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _hora,
                readOnly: true,
                onTap: _saving ? null : _pickTime,
                decoration: const InputDecoration(
                  labelText: 'Hora',
                  hintText: 'Toque para elegir',
                  prefixIcon: Icon(Icons.schedule),
                  suffixIcon: Icon(Icons.chevron_right),
                ),
                validator: (_) =>
                    _horaValue == null ? 'Elija la hora de la cita' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _notas,
                textInputAction: TextInputAction.newline,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  hintText: 'Ejemplo: llevar recetas anteriores',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: _saving
                    ? 'Guardando...'
                    : (_editing ? 'Guardar cambios' : 'Guardar cita'),
                icon: Icons.check,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 8),
              SecondaryButton(
                label: 'Cancelar',
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
              if (_editing) ...[
                const SizedBox(height: 8),
                SecondaryButton(
                  label: 'Eliminar cita',
                  icon: Icons.delete_outline,
                  danger: true,
                  onPressed: _saving ? null : _delete,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

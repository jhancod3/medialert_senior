import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import '../../data/models.dart';
import '../shared/form_sheet.dart';

/// Abre el formulario de medicina. Devuelve `true` si se guardó o eliminó.
Future<bool?> showMedicineForm(BuildContext context, {Medicina? medicina}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => MedicineFormSheet(medicina: medicina),
  );
}

class MedicineFormSheet extends ConsumerStatefulWidget {
  const MedicineFormSheet({super.key, this.medicina});

  final Medicina? medicina;

  @override
  ConsumerState<MedicineFormSheet> createState() => _MedicineFormSheetState();
}

class _MedicineFormSheetState extends ConsumerState<MedicineFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombre;
  late final TextEditingController _dosis;
  late final TextEditingController _indicadoPor;
  late final TextEditingController _duracion;
  late List<TimeOfDay> _horarios;
  bool _saving = false;
  String? _fotoPath;
  late DateTime _fechaInicio;

  bool get _editing => widget.medicina != null;

  @override
  void initState() {
    super.initState();
    final medicina = widget.medicina;
    _nombre = TextEditingController(text: medicina?.nombre ?? '');
    _dosis = TextEditingController(text: medicina?.dosis ?? '');
    _indicadoPor = TextEditingController(text: medicina?.indicadoPor ?? '');
    _fotoPath = medicina?.fotoPath ?? 'assets/images/app_logo.png';
    _fechaInicio = AppFormat.dayOnly(medicina?.fechaInicio ?? DateTime.now());

    _horarios = (medicina?.horarios ?? const ['08:00'])
        .map(AppFormat.timeFromKey)
        .toList();
    if (_horarios.isEmpty) {
      _horarios = [const TimeOfDay(hour: 8, minute: 0)];
    }

    final dias = medicina?.diasRestantes ?? 30;
    _duracion = TextEditingController(text: '${dias < 1 ? 1 : dias}');
  }

  @override
  void dispose() {
    _nombre.dispose();
    _dosis.dispose();
    _indicadoPor.dispose();
    _duracion.dispose();
    super.dispose();
  }

  Future<void> _pickFechaInicio() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Elija la fecha de inicio del tratamiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (picked != null && mounted) {
      setState(() => _fechaInicio = AppFormat.dayOnly(picked));
    }
  }

  Future<void> _pickTime(int index) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _horarios[index],
      helpText: 'Elija la hora de la toma',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minutos',
    );
    if (picked == null || !mounted) return;
    setState(() => _horarios[index] = picked);
  }

  void _addHorario() {
    if (_horarios.length >= 4) {
      _showMessage('Puede agregar hasta cuatro horarios.');
      return;
    }
    setState(() => _horarios.add(const TimeOfDay(hour: 20, minute: 0)));
  }

  void _removeHorario(int index) {
    if (_horarios.length == 1) {
      _showMessage('Debe quedar al menos un horario.');
      return;
    }
    setState(() => _horarios.removeAt(index));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final dias = int.tryParse(_duracion.text.trim()) ?? 0;
    if (dias < 1) {
      _showMessage('Escriba cuántos días debe tomar la medicina.');
      return;
    }
    if (_horarios.isEmpty) {
      _showMessage('Agregue al menos un horario.');
      return;
    }

    final horarios = _horarios.map(AppFormat.timeKey).toSet().toList()..sort();
    final medicina = Medicina(
      id: widget.medicina?.id ?? 0,
      nombre: _nombre.text.trim(),
      dosis: _dosis.text.trim(),
      horarios: horarios,
      fechaInicio: _fechaInicio,
      fechaFin: _fechaInicio.add(Duration(days: dias)),
      indicadoPor: _indicadoPor.text.trim(),
      fotoPath: _fotoPath,
    );

    setState(() => _saving = true);
    try {
      final controller = ref.read(healthDataProvider.notifier);
      if (_editing) {
        await controller.updateMedicina(medicina);
      } else {
        await controller.addMedicina(medicina);
      }
      if (!mounted) return;
      _showMessage(_editing ? 'Medicina actualizada.' : 'Medicina guardada.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('No se pudo guardar la medicina. Intente otra vez.');
    }
  }

  Future<void> _delete() async {
    final medicina = widget.medicina;
    if (medicina == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar esta medicina?'),
        content: Text(
          'Se borrará «${medicina.nombre}» y sus recordatorios pendientes. '
          'Las tomas que ya registró se conservan en el historial.',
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
      await ref.read(healthDataProvider.notifier).deleteMedicina(medicina.id);
      if (!mounted) return;
      _showMessage('Medicina eliminada.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('No se pudo eliminar la medicina. Intente otra vez.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FormSheet(
      title: _editing ? 'Editar medicina' : 'Nueva medicina',
      subtitle: _editing
          ? 'Cambie lo que necesite y guarde.'
          : 'Complete los datos del tratamiento.',
      onClose: () => Navigator.of(context).pop(),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nombre,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la medicina',
                  hintText: 'Ejemplo: Losartán 50 mg',
                  prefixIcon: Icon(Icons.medication_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Escriba el nombre de la medicina';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _dosis,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Dosis',
                  hintText: 'Ejemplo: 1 tableta',
                  prefixIcon: Icon(Icons.straighten_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Escriba la dosis indicada';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _indicadoPor,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Indicado por (opcional)',
                  hintText: 'Ejemplo: Dr. Vargas',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Fotografía del medicamento (RF12)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Asocie una foto de la caja o pastilla para reconocerla en la alarma.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 70,
                      height: 70,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Image.asset(
                        _fotoPath ?? 'assets/images/app_logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.medication, size: 36),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _fotoPath = (_fotoPath == 'assets/images/app_logo.png')
                              ? 'assets/images/medicinas_tab.png'
                              : 'assets/images/app_logo.png';
                        });
                        _showMessage('Foto del medicamento actualizada.');
                      },
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Cambiar foto'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Fecha de inicio del tratamiento (RF09)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                ),
                onPressed: _saving ? null : _pickFechaInicio,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text('Inicia: ${AppFormat.dateLong(_fechaInicio)}'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _duracion,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: '¿Cuántos días debe tomarlo?',
                  hintText: 'Ejemplo: 30',
                  prefixIcon: Icon(Icons.date_range_outlined),
                  suffixText: 'días',
                ),
                validator: (value) {
                  final dias = int.tryParse(value?.trim() ?? '');
                  if (dias == null || dias < 1) {
                    return 'Escriba un número de días mayor que cero';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Horarios', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Toque una hora para cambiarla.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var index = 0; index < _horarios.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                          ),
                          onPressed: _saving ? null : () => _pickTime(index),
                          icon: const Icon(Icons.schedule),
                          label: Text(AppFormat.time12(_horarios[index])),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: _saving ? null : () => _removeHorario(index),
                        tooltip: 'Quitar este horario',
                        icon: const Icon(Icons.remove_circle_outline, size: 28),
                      ),
                    ],
                  ),
                ),
              SecondaryButton(
                label: 'Agregar otro horario',
                icon: Icons.add,
                onPressed: _saving || _horarios.length >= 4
                    ? null
                    : _addHorario,
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: _saving
                    ? 'Guardando...'
                    : (_editing ? 'Guardar cambios' : 'Guardar medicina'),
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
                  label: 'Eliminar medicina',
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

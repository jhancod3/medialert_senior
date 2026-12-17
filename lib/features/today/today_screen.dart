import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/tts_service.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import '../../data/models.dart';
import '../appointments/appointment_form.dart';
import '../medicines/medicine_form.dart';
import 'alarm_dialog.dart';

/// Pantalla 03: «Hoy». Responde a «consultar recordatorio» sin ningún toque.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullName = ref.watch(authProvider).profile?.name.trim() ?? '';
    final firstName = fullName.isEmpty ? 'Rosa' : fullName.split(' ').first;
    final data = ref.watch(healthDataProvider);

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: const _AddButton(),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            130,
          ),
          children: [
            PageHeader(
              title: 'Hola, $firstName',
              subtitle: AppFormat.dateLong(DateTime.now()),
            ),
            const SizedBox(height: AppSpacing.lg),
            data.when(
              data: (snapshot) => _TodayContent(snapshot: snapshot),
              loading: () => const LoadingCard(),
              error: (error, stack) => ErrorStateCard(
                message: 'Revise el espacio de su teléfono e intente otra vez.',
                onRetry: () => ref.invalidate(healthDataProvider),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayContent extends ConsumerWidget {
  const _TodayContent({required this.snapshot});

  final HealthSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proximaToma = snapshot.proximaToma;
    final proximaCita = snapshot.proximaCita;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SecondaryButton(
          label: '🔊 Leer recordatorios de hoy en voz alta',
          onPressed: () {
            final sb = StringBuffer();
            if (proximaToma != null) {
              sb.write('Su próxima medicina es ${proximaToma.medicinaNombre}, dosis ${proximaToma.medicinaDosis}, programada para las ${proximaToma.horaLabel}. ');
            } else {
              sb.write('No tiene tomas pendientes para el día de hoy. ');
            }
            if (proximaCita != null) {
              sb.write('Su próxima cita es de ${proximaCita.especialidad} en ${proximaCita.lugar} el ${proximaCita.fechaLabel} a las ${proximaCita.horaLabel}.');
            } else {
              sb.write('No tiene citas próximas.');
            }
            final voiceEnabled = ref.read(settingsProvider).voice;
            ref.read(ttsServiceProvider).speak(sb.toString(), voiceEnabled: voiceEnabled);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (proximaToma != null)
          _NextMedicineCard(toma: proximaToma)
        else if (snapshot.medicinasActivas.isEmpty)
          const _NoMedicinesCard()
        else
          const _AllDoneCard(),
        const SectionTitle('Próxima cita'),
        if (proximaCita != null)
          EventCard(
            icon: Icons.event_available_outlined,
            title: proximaCita.especialidad,
            subtitle: '${proximaCita.lugar}\n${proximaCita.fechaLabel}',
            trailing: _HourLabel(proximaCita.horaLabel),
            onTap: () => showAppointmentForm(context, cita: proximaCita),
          )
        else
          _EmptyNote(
            message: 'No tiene citas próximas.',
            actionLabel: 'Agregar cita',
            onAction: () => showAppointmentForm(context),
          ),
        const SectionTitle('Hoy'),
        if (snapshot.tomasHoy.isEmpty)
          const _EmptyNote(message: 'Hoy no tiene tomas programadas.')
        else
          ...snapshot.tomasHoy.map(
            (toma) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: EventCard(
                icon: Icons.medication_outlined,
                title: toma.medicinaNombre,
                subtitle: _tomaSubtitle(toma),
                trailing: StatusChip(estado: toma.estado),
                onTap: toma.pendiente
                    ? () => _showTomaActions(context, ref, toma)
                    : null,
              ),
            ),
          ),
        const SectionTitle('Historial'),
        _HistorySummaryCard(snapshot: snapshot),
        const SizedBox(height: AppSpacing.md),
        const LimitNotice(),
      ],
    );
  }

  String _tomaSubtitle(Toma toma) {
    final base = '${toma.medicinaDosis} · ${toma.horaLabel}';
    if (!toma.estaPospuesta) return base;
    final hora = AppFormat.time12(TimeOfDay.fromDateTime(toma.pospuestaHasta!));
    return '$base\nPospuesta hasta las $hora';
  }
}

class _HourLabel extends StatelessWidget {
  const _HourLabel(this.hora);

  final String hora;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            hora,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextMedicineCard extends ConsumerWidget {
  const _NextMedicineCard({required this.toma});

  final Toma toma;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pospuesta = toma.pospuestaHasta;
    final pospuestaLabel =
        pospuesta != null && pospuesta.isAfter(DateTime.now())
        ? 'Pospuesta hasta las '
              '${AppFormat.time12(TimeOfDay.fromDateTime(pospuesta))}'
        : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 20,
                color: Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 8),
              Text(
                'SIGUIENTE MEDICINA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            toma.medicinaNombre,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${toma.medicinaDosis} · ${toma.horaLabel}',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          _PendingBadge(
            label: pospuestaLabel ?? 'Pendiente',
            icon: pospuestaLabel == null ? Icons.schedule : Icons.snooze,
          ),
          const SizedBox(height: 16),
          SecondaryButton(
            label: '🔔 Alarma a pantalla completa (RF14)',
            onPressed: () => showFullScreenAlarmDialog(context, toma: toma),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: 'Ya la tomé',
            icon: Icons.check,
            inverted: true,
            onPressed: () => _markTaken(context, ref),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: AppSpacing.touchTarget,
            child: TextButton.icon(
              onPressed: () => _postpone(context, ref),
              icon: const Icon(Icons.snooze, color: Colors.white),
              label: Text(
                'Posponer 10 minutos',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: AppSpacing.touchTarget,
            child: TextButton.icon(
              onPressed: () => _omit(context, ref),
              icon: const Icon(Icons.close, color: Colors.white),
              label: Text(
                'Omitir esta toma',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _markTaken(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(healthDataProvider.notifier).marcarTomada(toma.id);
      if (!context.mounted) return;
      _showSnack(context, 'Toma registrada. ¡Bien hecho!');
    } catch (_) {
      if (!context.mounted) return;
      _showSnack(context, 'No se pudo registrar la toma. Intente otra vez.');
    }
  }

  Future<void> _postpone(BuildContext context, WidgetRef ref) async {
    final recordatorio = DateTime.now().add(const Duration(minutes: 10));
    try {
      await ref.read(healthDataProvider.notifier).posponerToma(toma.id);
      if (!context.mounted) return;
      _showSnack(
        context,
        'Toma pospuesta hasta las '
        '${AppFormat.time12(TimeOfDay.fromDateTime(recordatorio))}.',
      );
    } catch (_) {
      if (!context.mounted) return;
      _showSnack(context, 'No se pudo posponer la toma. Intente otra vez.');
    }
  }

  Future<void> _omit(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Omitir esta toma?'),
        content: Text(
          'Se marcará como omitida «${toma.medicinaNombre}» '
          'de las ${toma.horaLabel}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sí, omitir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(healthDataProvider.notifier).omitirToma(toma.id);
      if (!context.mounted) return;
      _showSnack(context, 'Toma omitida.');
    } catch (_) {
      if (!context.mounted) return;
      _showSnack(context, 'No se pudo omitir la toma. Intente otra vez.');
    }
  }
}

class _PendingBadge extends StatelessWidget {
  const _PendingBadge({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoMedicinesCard extends StatelessWidget {
  const _NoMedicinesCard();

  @override
  Widget build(BuildContext context) {
    return EmptyStateCard(
      icon: Icons.medication_outlined,
      title: 'Aún no tiene medicinas',
      message: 'Agregue su primera medicina para recibir recordatorios de sus tomas.',
      actionLabel: 'Agregar medicina',
      onAction: () => showMedicineForm(context),
    );
  }
}

class _AllDoneCard extends StatelessWidget {
  const _AllDoneCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.successSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.check_circle_outline,
              color: colors.success,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Todo al día', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'No quedan tomas pendientes para hoy.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: colors.textBody, size: 24),
              const SizedBox(width: 10),
              Expanded(child: Text(message, style: theme.textTheme.bodyLarge)),
            ],
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            SecondaryButton(
              label: actionLabel!,
              icon: Icons.add,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({required this.snapshot});

  final HealthSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final adherencia = snapshot.adherencia;
    final registradas = snapshot.tomasTomadas + snapshot.tomasOmitidas;

    final adherenciaColor = adherencia == null
        ? colors.textBody
        : (adherencia >= 80
              ? colors.success
              : (adherencia >= 50 ? colors.warningText : colors.danger));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.insights_outlined,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Cumplimiento', style: theme.textTheme.titleMedium),
              ),
              if (adherencia != null)
                Text(
                  '$adherencia %',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: adherenciaColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            registradas == 0
                ? 'Aún no hay tomas registradas.'
                : '${snapshot.tomasTomadas} tomadas y '
                      '${snapshot.tomasOmitidas} omitidas '
                      'en los últimos 14 días.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Ver historial completo',
            icon: Icons.history,
            onPressed: () => context.push('/historial'),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200),
      child: PrimaryButton(
        label: 'Agregar',
        icon: Icons.add,
        onPressed: () => _showAddSheet(context),
      ),
    );
  }

  Future<void> _showAddSheet(BuildContext context) async {
    final theme = Theme.of(context);

    final selection = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '¿Qué desea agregar?',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                _AddOption(
                  icon: Icons.event_available_outlined,
                  label: 'Cita médica',
                  onTap: () => Navigator.pop(sheetContext, 'cita'),
                ),
                const SizedBox(height: 12),
                _AddOption(
                  icon: Icons.medication_outlined,
                  label: 'Medicamento',
                  onTap: () => Navigator.pop(sheetContext, 'medicina'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted) return;
    if (selection == 'cita') {
      await showAppointmentForm(context);
    } else if (selection == 'medicina') {
      await showMedicineForm(context);
    }
  }
}

class _AddOption extends StatelessWidget {
  const _AddOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 30, color: theme.colorScheme.primary),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
              const Icon(Icons.chevron_right, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showTomaActions(
  BuildContext context,
  WidgetRef ref,
  Toma toma,
) async {
  final theme = Theme.of(context);
  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(toma.medicinaNombre, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${toma.medicinaDosis} · ${toma.horaLabel}',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Ya la tomé',
                icon: Icons.check,
                onPressed: () => Navigator.pop(sheetContext, 'tomada'),
              ),
              const SizedBox(height: 8),
              SecondaryButton(
                label: 'Posponer 10 minutos',
                icon: Icons.snooze,
                onPressed: () => Navigator.pop(sheetContext, 'posponer'),
              ),
              const SizedBox(height: 8),
              SecondaryButton(
                label: 'No la tomé (omitir)',
                icon: Icons.close,
                danger: true,
                onPressed: () => Navigator.pop(sheetContext, 'omitir'),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (!context.mounted || action == null) return;

  try {
    if (action == 'tomada') {
      await ref.read(healthDataProvider.notifier).marcarTomada(toma.id);
      if (!context.mounted) return;
      _showSnack(context, 'Toma registrada. ¡Bien hecho!');
    } else if (action == 'posponer') {
      final recordatorio = DateTime.now().add(const Duration(minutes: 10));
      await ref.read(healthDataProvider.notifier).posponerToma(toma.id);
      if (!context.mounted) return;
      _showSnack(
        context,
        'Toma pospuesta hasta las '
        '${AppFormat.time12(TimeOfDay.fromDateTime(recordatorio))}.',
      );
    } else if (action == 'omitir') {
      await ref.read(healthDataProvider.notifier).omitirToma(toma.id);
      if (!context.mounted) return;
      _showSnack(context, 'Toma omitida.');
    }
  } catch (_) {
    if (!context.mounted) return;
    _showSnack(context, 'No se pudo actualizar la toma. Intente otra vez.');
  }
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

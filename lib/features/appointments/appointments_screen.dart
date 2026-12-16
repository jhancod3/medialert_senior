import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import 'appointment_form.dart';

/// Pantalla 08: «Mis citas». Separa próximas y pasadas (RF06).
class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(healthDataProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          children: [
            const PageHeader(
              title: 'Mis citas',
              subtitle: 'Toque una cita para verla, cambiarla o eliminarla',
            ),
            ...data.when(
              data: (snapshot) => _content(context, ref, snapshot),
              loading: () => [const LoadingCard()],
              error: (error, stack) => [
                ErrorStateCard(
                  message:
                      'Revise el espacio de su teléfono e intente otra vez.',
                  onRetry: () => ref.invalidate(healthDataProvider),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    HealthSnapshot snapshot,
  ) {
    if (snapshot.citas.isEmpty) {
      return [
        const SizedBox(height: AppSpacing.md),
        EmptyStateCard(
          icon: Icons.event_available_outlined,
          title: 'Aún no tiene citas',
          message:
              'Agregue su primera cita médica para tenerla siempre a la mano.',
          actionLabel: 'Agregar mi primera cita',
          onAction: () => showAppointmentForm(context),
        ),
        const SizedBox(height: AppSpacing.md),
        const LimitNotice(),
      ];
    }

    return [
      const SectionTitle('Próximas'),
      if (snapshot.citasProximas.isEmpty)
        const _SmallNote('No tiene citas próximas.')
      else
        ...snapshot.citasProximas.map(
          (cita) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: EventCard(
              icon: Icons.event_available_outlined,
              title: cita.especialidad,
              subtitle: '${cita.lugar}\n${cita.fechaLabel} · ${cita.horaLabel}',
              onTap: () => showAppointmentForm(context, cita: cita),
            ),
          ),
        ),
      const SectionTitle('Pasadas'),
      if (snapshot.citasPasadas.isEmpty)
        const _SmallNote('Todavía no tiene citas pasadas.')
      else
        ...snapshot.citasPasadas.map(
          (cita) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: EventCard(
              icon: Icons.history,
              iconColor: Theme.of(context).extension<MediColors>()!.textBody,
              title: cita.especialidad,
              subtitle: '${cita.lugar}\n${cita.fechaLabel} · ${cita.horaLabel}',
              onTap: () => showAppointmentForm(context, cita: cita),
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.lg),
      PrimaryButton(
        label: 'Agregar cita',
        icon: Icons.add,
        onPressed: () => showAppointmentForm(context),
      ),
      const SizedBox(height: AppSpacing.md),
      const LimitNotice(),
    ];
  }
}

class _SmallNote extends StatelessWidget {
  const _SmallNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;

    return AppCard(
      child: Row(
        children: [
          Icon(Icons.info_outline, color: colors.textBody, size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

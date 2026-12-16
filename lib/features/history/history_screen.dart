import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import '../../data/models.dart';

/// Historial de tomas de los últimos 14 días.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(healthDataProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 28),
          tooltip: 'Volver',
          onPressed: () => context.pop(),
        ),
        title: Text('Historial', style: theme.textTheme.headlineSmall),
      ),
      body: SafeArea(
        child: data.when(
          data: (snapshot) => _HistoryContent(snapshot: snapshot),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: ErrorStateCard(
              message: 'Revise el espacio de su teléfono e intente otra vez.',
              onRetry: () => ref.invalidate(healthDataProvider),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryContent extends StatelessWidget {
  const _HistoryContent({required this.snapshot});

  final HealthSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = snapshot.historialPorDia;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        Text('Últimos 14 días', style: theme.textTheme.bodyLarge),
        const SizedBox(height: AppSpacing.md),
        _SummaryCard(snapshot: snapshot),
        if (days.isEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          EmptyStateCard(
            icon: Icons.history,
            title: 'Aún no hay tomas',
            message:
                'Cuando registre una toma, aparecerá aquí con su fecha y hora.',
            actionLabel: 'Volver a Hoy',
            actionIcon: Icons.home_outlined,
            onAction: () => context.pop(),
          ),
        ] else
          for (final entry in days.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.lg,
                bottom: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppFormat.relativeDay(entry.key),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormat.dateLong(entry.key),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            ...entry.value.map(
              (toma) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: EventCard(
                  icon: switch (toma.estado) {
                    TomaEstado.tomada => Icons.check_circle_outline,
                    TomaEstado.omitida => Icons.cancel_outlined,
                    TomaEstado.pendiente => Icons.schedule,
                  },
                  title: toma.medicinaNombre,
                  subtitle: '${toma.medicinaDosis} · ${toma.horaLabel}',
                  trailing: StatusChip(estado: toma.estado),
                ),
              ),
            ),
          ],
        const SizedBox(height: AppSpacing.lg),
        const LimitNotice(),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.snapshot});

  final HealthSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final adherencia = snapshot.adherencia;
    final color = adherencia == null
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
              Text(
                adherencia == null ? '—' : '$adherencia %',
                style: theme.textTheme.headlineSmall?.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${snapshot.tomasTomadas} tomadas · '
            '${snapshot.tomasOmitidas} omitidas · '
            '${snapshot.tomasPendientes} pendientes',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (adherencia ?? 0) / 100,
              minHeight: 10,
              backgroundColor: colors.border,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'El porcentaje cuenta solo las tomas ya registradas.',
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
          ),
        ],
      ),
    );
  }
}

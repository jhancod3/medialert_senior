import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import '../../data/models.dart';
import 'medicine_form.dart';

/// Pantalla 10: «Mis medicinas» (RF10, RF11).
class MedicinesScreen extends ConsumerWidget {
  const MedicinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(healthDataProvider);
    final activas = data.asData?.value.tratamientosActivos;
    final subtitle = switch (activas) {
      null => 'Cargando sus tratamientos...',
      0 => 'Sin tratamientos activos',
      1 => '1 tratamiento activo',
      _ => '$activas tratamientos activos',
    };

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
            PageHeader(title: 'Mis medicinas', subtitle: subtitle),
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
    if (snapshot.medicinas.isEmpty) {
      return [
        const SizedBox(height: AppSpacing.md),
        EmptyStateCard(
          icon: Icons.medication_outlined,
          title: 'Aún no tiene medicinas',
          message: 'Agregue su primera medicina para recibir recordatorios de sus tomas.',
          actionLabel: 'Agregar mi primera medicina',
          onAction: () => showMedicineForm(context),
        ),
        const SizedBox(height: AppSpacing.md),
        const LimitNotice(),
      ];
    }

    return [
      const SizedBox(height: AppSpacing.md),
      const LimitNotice(),
      const SizedBox(height: AppSpacing.sm),
      ...snapshot.medicinas.map(
        (medicina) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _MedicineCard(
            medicina: medicina,
            onTap: () => showMedicineForm(context, medicina: medicina),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      PrimaryButton(
        label: 'Agregar medicina',
        icon: Icons.add,
        onPressed: () => showMedicineForm(context),
      ),
    ];
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({required this.medicina, required this.onTap});

  final Medicina medicina;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final activa = medicina.activa;
    final urgente = activa && medicina.diasRestantes <= 3;
    final chipColor = !activa
        ? colors.border
        : (urgente ? colors.warningSoft : colors.successSoft);
    final chipTextColor = !activa
        ? colors.textBody
        : (urgente ? colors.warningText : colors.success);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.medication_outlined,
                  color: theme.colorScheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(medicina.nombre, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${medicina.dosis} · ${medicina.horarios}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 28),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: chipColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      activa
                          ? Icons.inventory_2_outlined
                          : Icons.check_circle_outline,
                      size: 18,
                      color: chipTextColor,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        medicina.estadoLabel,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: chipTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (medicina.indicadoPor.trim().isNotEmpty) ...[
                const Spacer(),
                Flexible(
                  child: Text(
                    'Indicado por ${medicina.indicadoPor}',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

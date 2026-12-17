import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/notification_service.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';

/// Pantalla 15: «Ajustes» (RF21, RF22, RF23, RF24, RF27).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final profile = ref.watch(authProvider).profile;
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;

    final caregiverName = profile?.caregiverName?.trim() ?? '';
    final caregiverPhone = profile?.caregiverPhone?.trim() ?? '';
    final caregiverLabel = caregiverName.isEmpty
        ? 'Sin familiar vinculado · puede agregarlo en Ajustes'
        : caregiverPhone.isEmpty
        ? caregiverName
        : '$caregiverName · $caregiverPhone';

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
            const PageHeader(title: 'Ajustes', subtitle: 'Hágalo a su medida'),
            const SectionTitle('Accesibilidad'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tamaño de letra', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  SegmentedButton<double>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(Size(0, 52)),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: 1.0,
                        label: Text('A', style: TextStyle(fontSize: 15)),
                      ),
                      ButtonSegment(
                        value: 1.15,
                        label: Text('A', style: TextStyle(fontSize: 19)),
                      ),
                      ButtonSegment(
                        value: 1.3,
                        label: Text('A', style: TextStyle(fontSize: 23)),
                      ),
                    ],
                    selected: {settings.textScale},
                    onSelectionChanged: (values) =>
                        controller.setTextScale(values.first),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Así se verá el texto en la aplicación.',
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: settings.highContrast,
                    onChanged: controller.setHighContrast,
                    title: Text(
                      'Alto contraste',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'Letras y bordes más marcados',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: settings.darkMode,
                    onChanged: controller.setDarkMode,
                    title: Text(
                      'Modo oscuro',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'Colores oscuros para ambientes con poca luz',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: settings.voice,
                    onChanged: controller.setVoice,
                    title: Text(
                      'Lectura en voz alta',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'La app lee los recordatorios',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: settings.biometrics,
                    onChanged: controller.setBiometrics,
                    title: Text(
                      'Ingreso con huella',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'Opcional; también puede usar su PIN',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle('Acceso'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.lock_outline,
                  size: 28,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Bloquear la aplicación',
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  'Pedirá su PIN de 4 números para volver a entrar',
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.chevron_right, size: 28),
                onTap: () => ref.read(authProvider.notifier).lock(),
              ),
            ),
            const SectionTitle('Alarma'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Volumen de alarma', style: theme.textTheme.titleMedium),
                  Slider(
                    value: settings.alarmVolume,
                    divisions: 10,
                    label: '${(settings.alarmVolume * 100).round()} %',
                    onChanged: controller.setAlarmVolume,
                  ),
                  Row(
                    children: [
                      Icon(Icons.volume_off, color: colors.textBody),
                      const Spacer(),
                      Text(
                        '${(settings.alarmVolume * 100).round()} %',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const Spacer(),
                      Icon(Icons.volume_up, color: colors.textBody),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SecondaryButton(
                    label: '🔊 Probar alarma inmediata (en 5s)',
                    onPressed: () async {
                      await ref.read(notificationServiceProvider).testImmediateAlarm(
                        title: 'Prueba de alarma',
                        body: '¡La alarma está sonando correctamente!',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Alarma programada en 5 segundos. ¡Sal de la app o bloquea el teléfono para probar!'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SectionTitle('Cuidador'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.family_restroom,
                  size: 28,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Familiar vinculado',
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  caregiverLabel,
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.chevron_right, size: 28),
                onTap: () => _showMessage(
                  context,
                  'Vincular cuidador: siguiente paso del proyecto.',
                ),
              ),
            ),
            const SectionTitle('Historial'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.history,
                  size: 28,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Historial de tomas',
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  'Vea las tomas tomadas y omitidas de los últimos 14 días',
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.chevron_right, size: 28),
                onTap: () => context.push('/historial'),
              ),
            ),
            const SectionTitle('Datos y límites'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.translate,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text('Idioma', style: theme.textTheme.titleMedium),
                    subtitle: Text(
                      'Español · quechua próximamente',
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 28),
                    onTap: () =>
                        _showMessage(context, 'Idioma: español (por ahora).'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.delete_outline,
                      size: 28,
                      color: colors.danger,
                    ),
                    title: Text(
                      'Borrar mis datos',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.danger,
                      ),
                    ),
                    subtitle: Text(
                      'Elimina su cuenta y toda su información',
                      style: theme.textTheme.bodyMedium,
                    ),
                    onTap: () => _confirmDelete(context, ref, colors),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const LimitNotice(),
            const SizedBox(height: AppSpacing.md),
            Text(
              'MediAlert Senior · versión 0.1.0',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MediColors colors,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Borrar todos sus datos?'),
        content: const Text(
          'Se eliminarán su perfil, su PIN, sus citas, medicinas y '
          'recordatorios de este teléfono. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sí, borrar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(healthDataProvider.notifier).clearAll();
      } catch (_) {
        // Aun si la base local falla, el perfil y el PIN se borran igual.
      }
      await ref.read(authProvider.notifier).reset();
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tts_service.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/health_data_controller.dart';
import '../../data/models.dart';

/// Diálogo de Alarma a Pantalla Completa (RF14, RF12, RF17).
/// Muestra sonido, vibración, foto de la caja/pastilla, voz automática y botón de escucha.
Future<void> showFullScreenAlarmDialog(BuildContext context, {required Toma toma}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlarmDialogWidget(toma: toma),
  );
}

class AlarmDialogWidget extends ConsumerStatefulWidget {
  const AlarmDialogWidget({super.key, required this.toma});

  final Toma toma;

  @override
  ConsumerState<AlarmDialogWidget> createState() => _AlarmDialogWidgetState();
}

class _AlarmDialogWidgetState extends ConsumerState<AlarmDialogWidget> {
  @override
  void initState() {
    super.initState();
    // Voz automática al desplegarse la alarma (RF14)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _speakAlarmText();
    });
  }

  void _speakAlarmText() {
    final voiceEnabled = ref.read(settingsProvider).voice;
    final text = 'Atención. Hora de tomar su medicina: ${widget.toma.medicinaNombre}, dosis ${widget.toma.medicinaDosis}.';
    ref.read(ttsServiceProvider).speak(text, voiceEnabled: voiceEnabled);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final toma = widget.toma;

    return Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.alarm_on, size: 40, color: AppColors.danger),
                    const SizedBox(width: 12),
                    Text(
                      '¡HORA DE SU MEDICINA!',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Fotografía del medicamento (RF12)
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 180,
                      height: 180,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Image.asset(
                        toma.fotoPath ?? 'assets/images/app_logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.medication,
                          size: 90,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Nombre y Dosis
                Text(
                  toma.medicinaNombre,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.textStrong,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Dosis: ${toma.medicinaDosis}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.textBody,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Botón interactivo de Escuchar en Voz Alta
                SecondaryButton(
                  label: '🔊 Escuchar en voz alta',
                  onPressed: _speakAlarmText,
                ),
                const SizedBox(height: AppSpacing.xl),

                // Botón Gigante: Ya lo tomé
                PrimaryButton(
                  label: '✓ YA LO TOMÉ',
                  onPressed: () async {
                    await ref.read(healthDataProvider.notifier).marcarTomada(toma.id);
                    await ref.read(ttsServiceProvider).stop();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Botón Gigante: Recordar en 10 minutos (Aplazamiento RF15)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSpacing.touchTarget),
                  ),
                  onPressed: () async {
                    await ref.read(healthDataProvider.notifier).posponerToma(toma.id);
                    await ref.read(ttsServiceProvider).stop();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: const Text('⏰ RECORDAR EN 10 MINUTOS'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

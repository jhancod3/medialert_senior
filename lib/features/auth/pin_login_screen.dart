import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_models.dart';
import '../../core/auth/biometrics.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import 'pin_keypad.dart';

/// Pantalla 02: ingreso con PIN de 4 números (RF03).
class PinLoginScreen extends ConsumerStatefulWidget {
  const PinLoginScreen({super.key});

  @override
  ConsumerState<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends ConsumerState<PinLoginScreen> {
  String _pin = '';
  String? _error;
  int _blockedSeconds = 0;
  Timer? _timer;
  bool _biometricAvailable = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    Biometrics.isAvailable().then((value) {
      if (mounted) setState(() => _biometricAvailable = value);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final profile = ref.watch(authProvider).profile;
    final biometricsEnabled = ref.watch(settingsProvider).biometrics;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: AppSpacing.xl),
                        Icon(
                          Icons.lock_outline,
                          size: 44,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Hola, ${profile?.name ?? ''}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ingrese su PIN de 4 números',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.textBody,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PinDots(filled: _pin.length, error: _error != null),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          height: 52,
                          child: Center(
                            child: Text(
                              _blockedSeconds > 0
                                  ? 'Demasiados intentos. '
                                        'Espere $_blockedSeconds segundos.'
                                  : (_error ?? ''),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        PinKeypad(
                          enabled: _blockedSeconds == 0 && !_checking,
                          onDigit: _onDigit,
                          onBackspace: () {
                            if (_pin.isEmpty) return;
                            setState(() {
                              _pin = _pin.substring(0, _pin.length - 1);
                              _error = null;
                            });
                          },
                          onBiometric: biometricsEnabled && _biometricAvailable
                              ? _tryBiometrics
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: _forgotPin,
                          child: Text(
                            'Olvidé mi PIN',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _onDigit(String digit) async {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == 4) await _verify();
  }

  Future<void> _verify() async {
    setState(() => _checking = true);
    final ok = await ref.read(authProvider.notifier).unlock(_pin);
    if (!mounted) return;

    if (ok) return;

    final attempts = ref.read(authProvider).attempts;
    setState(() {
      _checking = false;
      _pin = '';
      if (attempts >= kMaxPinAttempts) {
        _startBlock();
      } else {
        _error = 'PIN incorrecto. Intento $attempts de $kMaxPinAttempts.';
      }
    });
  }

  void _startBlock() {
    setState(() {
      _blockedSeconds = 30;
      _error = null;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _blockedSeconds--);
      if (_blockedSeconds <= 0) {
        timer.cancel();
        setState(() => _blockedSeconds = 0);
      }
    });
  }

  Future<void> _tryBiometrics() async {
    final ok = await Biometrics.authenticate(
      'Ingrese con su huella a MediAlert Senior',
    );
    if (ok && mounted) {
      ref.read(authProvider.notifier).unlockWithBiometrics();
    }
  }

  Future<void> _forgotPin() async {
    final colors = Theme.of(context).extension<MediColors>()!;
    final auth = ref.read(authProvider.notifier);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Olvidó su PIN?'),
        content: const Text(
          'El PIN no se puede recuperar porque no lo guardamos escrito.\n\n'
          'Si empieza de nuevo, se borrarán su nombre, su PIN y los datos '
          'guardados en este teléfono. Tendrá que registrarse otra vez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Borrar y empezar de nuevo'),
          ),
        ],
      ),
    );

    if (confirmed == true) await auth.reset();
  }
}

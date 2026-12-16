import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import 'pin_keypad.dart';

/// Creación del PIN de 4 números (RF03).
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String? _first;
  String _current = '';
  String? _error;

  void _onDigit(String digit) {
    if (_current.length >= 4) return;
    setState(() {
      _current += digit;
      _error = null;
    });
    if (_current.length == 4) _submit();
  }

  Future<void> _submit() async {
    if (_first == null) {
      setState(() {
        _first = _current;
        _current = '';
      });
      return;
    }

    if (_first != _current) {
      setState(() {
        _error = 'Los números no coinciden. Intente otra vez.';
        _first = null;
        _current = '';
      });
      return;
    }

    await ref.read(authProvider.notifier).createPin(_current);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final confirming = _first != null;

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
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          confirming ? 'Repita su PIN' : 'Cree su PIN',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Elija 4 números. Los usará cada vez que '
                          'entre a la aplicación.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.textBody,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PinDots(filled: _current.length, error: _error != null),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              _error ?? '',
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
                          onDigit: _onDigit,
                          onBackspace: () {
                            if (_current.isEmpty) return;
                            setState(() {
                              _current = _current.substring(
                                0,
                                _current.length - 1,
                              );
                              _error = null;
                            });
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'No comparta su PIN con nadie.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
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
}

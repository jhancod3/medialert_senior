import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Puntos que muestran cuántos números del PIN se llevan escritos.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.filled,
    this.length = 4,
    this.error = false,
  });

  final int filled;
  final int length;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MediColors>()!;
    final accent = error
        ? colors.danger
        : Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (index) {
        final isFilled = index < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 22,
          height: 22,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled ? accent : Colors.transparent,
            border: Border.all(
              color: isFilled ? accent : colors.border,
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}

/// Teclado numérico grande para el PIN (RNF02: teclas de 68 dp).
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final rows = <List<Widget>>[
      [_digit('1'), _digit('2'), _digit('3')],
      [_digit('4'), _digit('5'), _digit('6')],
      [_digit('7'), _digit('8'), _digit('9')],
      [
        onBiometric != null
            ? _key(
                onTap: enabled ? onBiometric : null,
                child: Icon(
                  Icons.fingerprint,
                  size: 34,
                  color: enabled
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).disabledColor,
                ),
              )
            : const Expanded(child: SizedBox()),
        _digit('0'),
        _key(
          onTap: enabled ? onBackspace : null,
          child: const Icon(Icons.backspace_outlined, size: 28),
        ),
      ],
    ];

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: row),
          ),
      ],
    );
  }

  Widget _digit(String value) {
    return _key(
      onTap: enabled ? () => onDigit(value) : null,
      child: Text(
        value,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 30,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _key({required Widget child, VoidCallback? onTap}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: _KeyButton(onTap: onTap, child: child),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;

    return Semantics(
      button: true,
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 68,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

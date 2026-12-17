import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/utils/tts_service.dart';

// Paleta propia de la bienvenida. Se mantiene local para no alterar el tema
// del resto de la aplicación.
const _tealDark = Color(0xFF005B66);
const _mint = Color(0xFFD8F0F1);
const _mintSoft = Color(0xFFEDF8F8);
const _background = Color(0xFFF7F8FC);
const _ink = Color(0xFF25313B);
const _inkBody = Color(0xFF46515B);
const _muted = Color(0xFF65727D);
const _headerName = Color(0xFF164E57);
const _warningSoft = Color(0xFFFFF1C7);
const _warningInk = Color(0xFF6B5320);
const _switchOffBorder = Color(0xFFD7E2E5);
const _switchOffTrack = Color(0xFFE4EAEC);
const _switchOffOutline = Color(0xFFB9C6CA);

/// Pantalla 01: bienvenida con consentimiento informado (RF01, RF02, RF28).
///
/// El diseño se organiza en tres zonas: encabezado celeste con el logotipo,
/// contenido informativo desplazable y acciones fijas en la parte inferior.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _accepted = false;

  void _toggleAccepted() => setState(() => _accepted = !_accepted);

  void _readAloud() {
    final voiceEnabled = ref.read(settingsProvider).voice;
    ref.read(ttsServiceProvider).speak(
      'Bienvenido a MediAlert Senior. Aplicación de agenda médica y recordatorio de medicamentos para el adulto mayor. Por favor, lea y acepte el consentimiento para continuar.',
      voiceEnabled: voiceEnabled,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Leyendo en voz alta...'),
        ),
      );
  }

  void _continue() => ref.read(authProvider.notifier).acceptConsent();

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final headerMinHeight = (screenHeight * 0.28).clamp(236.0, 300.0);

    return Scaffold(
      backgroundColor: _background,
      body: Column(
        children: [
          _WelcomeHeader(minHeight: headerMinHeight),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Antes de empezar',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Guardaremos solo su nombre, sus citas y los medicamentos '
                    'que usted registre. No pedimos DNI ni diagnósticos.',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: _inkBody,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _InfoNotice(),
                  const SizedBox(height: 22),
                  Semantics(
                    container: true,
                    toggled: _accepted,
                    label: 'Acepto el uso de mis datos',
                    onTap: _toggleAccepted,
                    child: ExcludeSemantics(
                      child: _ConsentSwitch(
                        value: _accepted,
                        onTap: _toggleAccepted,
                        onChanged: (value) => setState(() => _accepted = value),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _BottomActions(
            canContinue: _accepted,
            onReadAloud: _readAloud,
            onContinue: _continue,
          ),
        ],
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.minHeight});

  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_mintSoft, _mint],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 106,
                height: 106,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _tealDark.withValues(alpha: 0.10),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/capsula_logo.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  semanticLabel: 'Cápsula médica, logotipo de MediAlert Senior',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'MediAlert Senior',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _headerName,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Sus citas y medicinas, a tiempo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: _muted,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoNotice extends StatelessWidget {
  const _InfoNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _warningSoft,
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _warningInk, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Esta app le recuerda lo que usted registró. Siga siempre las '
              'indicaciones de su médico.',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _warningInk,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentSwitch extends StatelessWidget {
  const _ConsentSwitch({
    required this.value,
    required this.onTap,
    required this.onChanged,
  });

  final bool value;
  final VoidCallback onTap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: value ? _tealDark : _switchOffBorder,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Acepto el uso de mis datos',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IgnorePointer(
                child: Transform.scale(
                  scale: 1.15,
                  child: Switch(
                    value: value,
                    onChanged: onChanged,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _tealDark,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: _switchOffTrack,
                    trackOutlineColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? _tealDark
                          : _switchOffOutline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.canContinue,
    required this.onReadAloud,
    required this.onContinue,
  });

  final bool canContinue;
  final VoidCallback onReadAloud;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: _background,
        border: Border(top: BorderSide(color: Color(0xFFE2ECEE))),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(24, 14, 24, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onReadAloud,
                icon: const Icon(Icons.volume_up_outlined, size: 22),
                label: const Text('Léamelo en voz alta'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _tealDark,
                  minimumSize: const Size.fromHeight(54),
                  side: const BorderSide(color: _tealDark, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: canContinue ? onContinue : null,
                style: FilledButton.styleFrom(
                  backgroundColor: _tealDark,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFCBD9DB),
                  disabledForegroundColor: const Color(0xFF4F6065),
                  minimumSize: const Size.fromHeight(58),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Aceptar y continuar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

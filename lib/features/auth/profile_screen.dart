import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

/// Registro del perfil del adulto mayor (RF01).
/// Esta pantalla no está en las 15 láminas y el informe la necesita.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _year = TextEditingController();
  final _caregiverName = TextEditingController();
  final _caregiverPhone = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    _caregiverName.dispose();
    _caregiverPhone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<MediColors>()!;
    final currentYear = DateTime.now().year;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            children: [
              const PageHeader(
                title: 'Sus datos',
                subtitle: 'Solo lo necesario para personalizar la aplicación.',
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(labelText: 'Su nombre'),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.length < 2) return 'Escriba su nombre';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _year,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Año de nacimiento',
                  hintText: 'Ejemplo: 1948',
                ),
                validator: (value) {
                  final year = int.tryParse(value?.trim() ?? '');
                  if (year == null) return 'Escriba su año de nacimiento';
                  if (year < 1900 || year > currentYear) {
                    return 'Escriba un año entre 1900 y $currentYear';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Familiar o cuidador (opcional)',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Si una toma queda omitida, podemos avisarle.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textBody,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _caregiverName,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Nombre del familiar',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _caregiverPhone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Teléfono del familiar',
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: _saving ? 'Guardando…' : 'Continuar',
                icon: Icons.arrow_forward,
                onPressed: _saving ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No pedimos DNI, diagnóstico ni datos de su seguro.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);

    final caregiverName = _caregiverName.text.trim();
    final caregiverPhone = _caregiverPhone.text.trim();

    await ref
        .read(authProvider.notifier)
        .saveProfile(
          UserProfile(
            name: _name.text.trim(),
            birthYear: int.parse(_year.text.trim()),
            caregiverName: caregiverName.isEmpty ? null : caregiverName,
            caregiverPhone: caregiverPhone.isEmpty ? null : caregiverPhone,
          ),
        );

    if (mounted) setState(() => _saving = false);
  }
}

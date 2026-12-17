import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ajustes que afectan a toda la app (RF21, RF22, RF23, Modo Oscuro).
class AppSettings {
  const AppSettings({
    this.textScale = 1.0,
    this.highContrast = false,
    this.voice = true,
    this.biometrics = false,
    this.alarmVolume = 0.8,
    this.darkMode = false,
  });

  final double textScale;
  final bool highContrast;
  final bool voice;
  final bool biometrics;
  final double alarmVolume;
  final bool darkMode;

  AppSettings copyWith({
    double? textScale,
    bool? highContrast,
    bool? voice,
    bool? biometrics,
    double? alarmVolume,
    bool? darkMode,
  }) {
    return AppSettings(
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
      voice: voice ?? this.voice,
      biometrics: biometrics ?? this.biometrics,
      alarmVolume: alarmVolume ?? this.alarmVolume,
      darkMode: darkMode ?? this.darkMode,
    );
  }
}

class SettingsController extends Notifier<AppSettings> {
  static const _kTextScale = 'settings_text_scale';
  static const _kHighContrast = 'settings_high_contrast';
  static const _kVoice = 'settings_voice';
  static const _kBiometrics = 'settings_biometrics';
  static const _kAlarmVolume = 'settings_alarm_volume';
  static const _kDarkMode = 'settings_dark_mode';

  SharedPreferences? _prefs;
  bool _hydrating = false;
  bool _userChanged = false;

  @override
  AppSettings build() {
    _hydrate();
    return const AppSettings();
  }

  /// Lee los ajustes guardados. La app abre con valores por defecto y se
  /// actualiza en cuanto el teléfono responde.
  Future<void> _hydrate() async {
    if (_hydrating) return;
    _hydrating = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      if (_userChanged) return;
      state = AppSettings(
        textScale: _validTextScale(prefs.getDouble(_kTextScale) ?? 1.0),
        highContrast: prefs.getBool(_kHighContrast) ?? false,
        voice: prefs.getBool(_kVoice) ?? true,
        biometrics: prefs.getBool(_kBiometrics) ?? false,
        alarmVolume: (prefs.getDouble(_kAlarmVolume) ?? 0.8)
            .clamp(0.0, 1.0)
            .toDouble(),
        darkMode: prefs.getBool(_kDarkMode) ?? false,
      );
    } catch (_) {
      // Si el almacenamiento no responde, se usan los valores por defecto.
    }
  }

  static double _validTextScale(double value) {
    const allowed = [1.0, 1.15, 1.3];
    if (allowed.contains(value)) return value;
    if (value < 1.075) return 1.0;
    if (value < 1.225) return 1.15;
    return 1.3;
  }

  Future<void> _persist() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      await prefs.setDouble(_kTextScale, state.textScale);
      await prefs.setBool(_kHighContrast, state.highContrast);
      await prefs.setBool(_kVoice, state.voice);
      await prefs.setBool(_kBiometrics, state.biometrics);
      await prefs.setDouble(_kAlarmVolume, state.alarmVolume);
      await prefs.setBool(_kDarkMode, state.darkMode);
    } catch (_) {
      // La app sigue funcionando aunque no se pueda guardar el ajuste.
    }
  }

  void _change(AppSettings value) {
    _userChanged = true;
    state = value;
    _persist();
  }

  void setTextScale(double value) =>
      _change(state.copyWith(textScale: _validTextScale(value)));

  void setHighContrast(bool value) =>
      _change(state.copyWith(highContrast: value));

  void setVoice(bool value) => _change(state.copyWith(voice: value));

  void setBiometrics(bool value) => _change(state.copyWith(biometrics: value));

  void setAlarmVolume(double value) =>
      _change(state.copyWith(alarmVolume: value.clamp(0.0, 1.0).toDouble()));

  void setDarkMode(bool value) => _change(state.copyWith(darkMode: value));
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

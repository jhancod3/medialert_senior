import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_models.dart';

/// Controla el flujo de acceso.
///
/// El PIN nunca se guarda en texto plano: se guarda un hash SHA-256 con sal
/// aleatoria en el almacenamiento seguro del teléfono (RNF12).
class AuthController extends Notifier<AuthState> {
  static const _kName = 'profile_name';
  static const _kYear = 'profile_year';
  static const _kCareName = 'caregiver_name';
  static const _kCarePhone = 'caregiver_phone';
  static const _kConsent = 'consent_date';
  static const _kAttempts = 'pin_attempts';
  static const _kSalt = 'pin_salt';
  static const _kHash = 'pin_hash';

  static const _secure = FlutterSecureStorage();

  /// Si el almacenamiento seguro no responde, la app no puede quedarse
  /// esperando: se usa el respaldo y se continúa.
  static const _secureTimeout = Duration(seconds: 3);

  SharedPreferences? _prefs;

  @override
  AuthState build() => const AuthState(stage: AuthStage.welcome);

  Future<SharedPreferences> _prefsInstance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> load() async {
    final prefs = await _prefsInstance();
    final name = prefs.getString(_kName);
    final year = prefs.getInt(_kYear);

    if (name == null || name.isEmpty || year == null) {
      state = const AuthState(stage: AuthStage.welcome);
      return;
    }

    final profile = UserProfile(
      name: name,
      birthYear: year,
      caregiverName: prefs.getString(_kCareName),
      caregiverPhone: prefs.getString(_kCarePhone),
    );

    final hash = await _readSecret(_kHash);
    if (hash == null || hash.isEmpty) {
      state = AuthState(stage: AuthStage.createPin, profile: profile);
      return;
    }

    state = AuthState(
      stage: AuthStage.locked,
      profile: profile,
      attempts: prefs.getInt(_kAttempts) ?? 0,
    );
  }

  void acceptConsent() {
    state = state.copyWith(stage: AuthStage.profile);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await _prefsInstance();
    await prefs.setString(_kName, profile.name);
    await prefs.setInt(_kYear, profile.birthYear);
    await prefs.setString(_kCareName, profile.caregiverName ?? '');
    await prefs.setString(_kCarePhone, profile.caregiverPhone ?? '');
    await prefs.setString(_kConsent, DateTime.now().toIso8601String());

    state = state.copyWith(stage: AuthStage.createPin, profile: profile);
  }

  Future<void> createPin(String pin) async {
    final prefs = await _prefsInstance();
    final salt = _randomSalt();
    await _writeSecret(_kSalt, salt);
    await _writeSecret(_kHash, _hashPin(pin, salt));
    await prefs.setInt(_kAttempts, 0);

    state = state.copyWith(stage: AuthStage.unlocked, attempts: 0);
  }

  Future<bool> unlock(String pin) async {
    final prefs = await _prefsInstance();
    final salt = await _readSecret(_kSalt);
    final hash = await _readSecret(_kHash);
    if (salt == null || hash == null) return false;

    if (_hashPin(pin, salt) == hash) {
      await prefs.setInt(_kAttempts, 0);
      state = state.copyWith(stage: AuthStage.unlocked, attempts: 0);
      return true;
    }

    final attempts = state.attempts + 1;
    await prefs.setInt(_kAttempts, attempts);
    state = state.copyWith(attempts: attempts);
    return false;
  }

  /// Entrada con huella: solo se llega aquí si el sistema ya verificó al usuario.
  void unlockWithBiometrics() {
    state = state.copyWith(stage: AuthStage.unlocked, attempts: 0);
  }

  void lock() {
    state = state.copyWith(stage: AuthStage.locked);
  }

  /// Borra el perfil y el PIN de este teléfono y vuelve a la bienvenida
  /// (RF27 y salida para «Olvidé mi PIN»).
  Future<void> reset() async {
    final prefs = await _prefsInstance();
    for (final key in [
      _kName,
      _kYear,
      _kCareName,
      _kCarePhone,
      _kConsent,
      _kAttempts,
      'fallback_$_kSalt',
      'fallback_$_kHash',
    ]) {
      await prefs.remove(key);
    }
    await _deleteSecret(_kSalt);
    await _deleteSecret(_kHash);

    state = const AuthState(stage: AuthStage.welcome);
  }

  String _randomSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPin(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  Future<void> _writeSecret(String key, String value) async {
    try {
      await _secure.write(key: key, value: value).timeout(_secureTimeout);
      return;
    } catch (_) {
      // Respaldo para plataformas sin almacenamiento seguro (por ejemplo web)
      // o que no responden a tiempo.
    }
    final prefs = await _prefsInstance();
    await prefs.setString('fallback_$key', value);
  }

  Future<String?> _readSecret(String key) async {
    try {
      final value = await _secure.read(key: key).timeout(_secureTimeout);
      if (value != null) return value;
    } catch (_) {
      // Continúa con el respaldo.
    }
    final prefs = await _prefsInstance();
    return prefs.getString('fallback_$key');
  }

  Future<void> _deleteSecret(String key) async {
    try {
      await _secure.delete(key: key).timeout(_secureTimeout);
    } catch (_) {
      // Si no se puede borrar del almacenamiento seguro, el respaldo ya se
      // eliminó arriba.
    }
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

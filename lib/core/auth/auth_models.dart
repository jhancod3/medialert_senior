/// Etapas del acceso a la aplicación (RF01, RF02, RF03).
enum AuthStage {
  /// Primera vez: bienvenida y consentimiento.
  welcome,

  /// Datos del adulto mayor (pantalla que falta en el informe).
  profile,

  /// Creación del PIN de 4 números.
  createPin,

  /// La app está bloqueada, pide el PIN.
  locked,

  /// Dentro de la aplicación.
  unlocked,
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.birthYear,
    this.caregiverName,
    this.caregiverPhone,
  });

  final String name;
  final int birthYear;
  final String? caregiverName;
  final String? caregiverPhone;
}

class AuthState {
  const AuthState({required this.stage, this.profile, this.attempts = 0});

  final AuthStage stage;
  final UserProfile? profile;
  final int attempts;

  AuthState copyWith({AuthStage? stage, UserProfile? profile, int? attempts}) {
    return AuthState(
      stage: stage ?? this.stage,
      profile: profile ?? this.profile,
      attempts: attempts ?? this.attempts,
    );
  }
}

/// Intentos fallidos permitidos antes de bloquear el teclado (RNF07).
const int kMaxPinAttempts = 5;

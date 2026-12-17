import 'package:material_ui/material_ui.dart';

/// Paleta base del informe (Tabla 3). Todos los contrastes fueron verificados
/// numéricamente contra WCAG AA antes de usarse.
class AppColors {
  const AppColors._();

  static const primary = Color(0xFF015364);
  static const primaryDark = Color(0xFF00303A);
  static const background = Color(0xFFF8F8FF);
  static const surface = Color(0xFFFFFFFF);
  static const textStrong = Color(0xFF1F2937);
  static const textBody = Color(0xFF4B5563);
  static const border = Color(0xFFE5E7EB);

  static const success = Color(0xFF047857);
  static const successSoft = Color(0xFFD1FAE5);
  static const successIndicator = Color(0xFF10B981);

  static const danger = Color(0xFFB91C1C);
  static const dangerSoft = Color(0xFFFEE2E2);
  static const dangerIndicator = Color(0xFFEF4444);

  static const warning = Color(0xFFF59E0B);
  static const warningSoft = Color(0xFFFEF3C7);
  static const warningText = Color(0xFF92400E);
}

/// Espaciado base. Todo múltiplo de 8 dp para cumplir RNF02.
class AppSpacing {
  const AppSpacing._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const page = 20.0;
  static const touchTarget = 56.0;
  static const radius = 20.0;
}

/// Colores semánticos que cambian entre tema normal y alto contraste.
@immutable
class MediColors extends ThemeExtension<MediColors> {
  const MediColors({
    required this.surface,
    required this.textStrong,
    required this.textBody,
    required this.border,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
    required this.warning,
    required this.warningSoft,
    required this.warningText,
  });

  final Color surface;
  final Color textStrong;
  final Color textBody;
  final Color border;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;
  final Color warning;
  final Color warningSoft;
  final Color warningText;

  @override
  MediColors copyWith({
    Color? surface,
    Color? textStrong,
    Color? textBody,
    Color? border,
    Color? success,
    Color? successSoft,
    Color? danger,
    Color? dangerSoft,
    Color? warning,
    Color? warningSoft,
    Color? warningText,
  }) {
    return MediColors(
      surface: surface ?? this.surface,
      textStrong: textStrong ?? this.textStrong,
      textBody: textBody ?? this.textBody,
      border: border ?? this.border,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      warningText: warningText ?? this.warningText,
    );
  }

  @override
  MediColors lerp(ThemeExtension<MediColors>? other, double t) {
    if (other is! MediColors) return this;
    return MediColors(
      surface: Color.lerp(surface, other.surface, t)!,
      textStrong: Color.lerp(textStrong, other.textStrong, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  /// Tamaños del informe: cuerpo 18, títulos 24–28, alarma 34, botones 19.
  /// Se construyen con Nunito, la tipografía elegida en la guía de estilo.
  static TextTheme _textTheme(Color strong, Color body) {
    TextStyle style(
      double size,
      FontWeight weight,
      Color color, {
      double height = 1.3,
      double? letterSpacing,
    }) {
      return TextStyle(
        fontFamily: 'Nunito',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    return TextTheme(
      displaySmall: style(34, FontWeight.w800, strong, height: 1.15),
      headlineMedium: style(28, FontWeight.w800, strong, height: 1.2),
      headlineSmall: style(24, FontWeight.w700, strong, height: 1.25),
      titleLarge: style(22, FontWeight.w700, strong),
      titleMedium: style(20, FontWeight.w700, strong),
      bodyLarge: style(18, FontWeight.w400, body, height: 1.45),
      bodyMedium: style(16, FontWeight.w400, body, height: 1.45),
      labelLarge: style(19, FontWeight.w700, Colors.white, height: 1.2),
      labelMedium: style(16, FontWeight.w700, strong, height: 1.2),
      labelSmall: style(
        14,
        FontWeight.w700,
        body,
        height: 1.2,
        letterSpacing: 0.6,
      ),
    );
  }

  static ThemeData build({bool highContrast = false}) {
    final strong = highContrast ? Colors.black : AppColors.textStrong;
    final body = highContrast ? const Color(0xFF111827) : AppColors.textBody;
    final background = highContrast ? Colors.white : AppColors.background;
    final surface = Colors.white;
    final border = highContrast ? Colors.black : AppColors.border;
    final primary = highContrast ? AppColors.primaryDark : AppColors.primary;

    final scheme = ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: strong,
      outline: border,
    );

    final textTheme = _textTheme(strong, body);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [
        MediColors(
          surface: surface,
          textStrong: strong,
          textBody: body,
          border: border,
          success: AppColors.success,
          successSoft: AppColors.successSoft,
          danger: AppColors.danger,
          dangerSoft: AppColors.dangerSoft,
          warning: AppColors.warning,
          warningSoft: AppColors.warningSoft,
          warningText: AppColors.warningText,
        ),
      ],
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: body,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        hintStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 18,
          color: body.withValues(alpha: 0.7),
        ),
        helperStyle: TextStyle(fontFamily: 'Nunito', fontSize: 15, color: body),
        errorStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.danger,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppSpacing.touchTarget),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size.fromHeight(AppSpacing.touchTarget),
          textStyle: textTheme.labelLarge?.copyWith(color: primary),
          side: BorderSide(color: primary, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 84,
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Nunito',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: strong,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(size: 28, color: selected ? primary : body);
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return null;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return null;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: strong,
        contentTextStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  static ThemeData buildDark({bool highContrast = false}) {
    final strong = Colors.white;
    final body = const Color(0xFFD1D5DB);
    final background = const Color(0xFF0F172A);
    final surface = const Color(0xFF1E293B);
    final border = const Color(0xFF334155);
    final primary = const Color(0xFF2DD4BF);

    final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: Brightness.dark).copyWith(
      primary: primary,
      onPrimary: Colors.black,
      surface: surface,
      onSurface: strong,
      outline: border,
    );

    final textTheme = _textTheme(strong, body);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [
        MediColors(
          surface: surface,
          textStrong: strong,
          textBody: body,
          border: border,
          success: const Color(0xFF34D399),
          successSoft: const Color(0xFF064E3B),
          danger: const Color(0xFFF87171),
          dangerSoft: const Color(0xFF7F1D1D),
          warning: const Color(0xFFFBBF24),
          warningSoft: const Color(0xFF78350F),
          warningText: const Color(0xFFFDE68A),
        ),
      ],
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: body,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        hintStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 18,
          color: body.withValues(alpha: 0.7),
        ),
        helperStyle: TextStyle(fontFamily: 'Nunito', fontSize: 15, color: body),
        errorStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.danger,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.black,
          minimumSize: const Size.fromHeight(AppSpacing.touchTarget),
          textStyle: textTheme.labelLarge?.copyWith(color: Colors.black),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size.fromHeight(AppSpacing.touchTarget),
          textStyle: textTheme.labelLarge?.copyWith(color: primary),
          side: BorderSide(color: primary, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 84,
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.2),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Nunito',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: strong,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(size: 28, color: selected ? primary : body);
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.black;
          return null;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return null;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surface,
        contentTextStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: strong,
        ),
      ),
    );
  }
}

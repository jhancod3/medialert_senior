import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medialert_senior/app.dart';
import 'package:medialert_senior/core/auth/auth_controller.dart';
import 'package:medialert_senior/core/auth/auth_models.dart';
import 'package:medialert_senior/data/health_data_controller.dart';

import 'fake_medi_repository.dart';

/// Pantalla de prueba de 540x1200 lógicos: equivalente a un teléfono real,
/// suficiente para que el ListView construya todos los botones.
Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mediRepositoryProvider.overrideWithValue(FakeMediRepository()),
      ],
      child: const MediAlertApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Marca el consentimiento y continúa, como lo haría una persona real.
Future<void> _acceptConsent(WidgetTester tester) async {
  await tester.tap(find.text('Acepto el uso de mis datos'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Aceptar y continuar'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Simula el almacenamiento seguro del teléfono (en las pruebas no existe).
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('pide consentimiento antes de dejar entrar', (tester) async {
    await _pumpApp(tester);

    expect(find.text('MediAlert Senior'), findsOneWidget);
    expect(find.text('Antes de empezar'), findsOneWidget);
    expect(find.text('Acepto el uso de mis datos'), findsOneWidget);

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Aceptar y continuar'),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Medicinas'), findsNothing);
  });

  testWidgets('el consentimiento lleva al registro del perfil', (tester) async {
    await _pumpApp(tester);

    await _acceptConsent(tester);

    expect(find.text('Sus datos'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('registro y PIN de 4 números abren la pantalla Hoy', (
    tester,
  ) async {
    await _pumpApp(tester);

    await _acceptConsent(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Torres');
    await tester.enterText(find.byType(TextFormField).at(1), '1948');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Cree su PIN'), findsOneWidget);

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Repita su PIN'), findsOneWidget);

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Hola, Ana'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('al reabrir pide el PIN y bloquea tras 5 intentos', (
    tester,
  ) async {
    // Crea el PIN como en el primer uso.
    final first = ProviderContainer(
      overrides: [
        mediRepositoryProvider.overrideWithValue(FakeMediRepository()),
      ],
    );
    addTearDown(first.dispose);
    first.read(authProvider.notifier).acceptConsent();
    await first
        .read(authProvider.notifier)
        .saveProfile(const UserProfile(name: 'Ana Torres', birthYear: 1948));
    await first.read(authProvider.notifier).createPin('1234');

    // Simula cerrar y volver a abrir la aplicación.
    final second = ProviderContainer(
      overrides: [
        mediRepositoryProvider.overrideWithValue(FakeMediRepository()),
      ],
    );
    addTearDown(second.dispose);
    await second.read(authProvider.notifier).load();
    expect(second.read(authProvider).stage, AuthStage.locked);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: second, child: const MediAlertApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hola, Ana Torres'), findsOneWidget);
    expect(find.text('Ingrese su PIN de 4 números'), findsOneWidget);

    // Cinco intentos incorrectos.
    for (var attempt = 0; attempt < 5; attempt++) {
      for (var digit = 0; digit < 4; digit++) {
        await tester.tap(find.text('9'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('Demasiados intentos'), findsOneWidget);

    // El teclado se desbloquea a los 30 segundos; ahora el PIN correcto.
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Hola, Ana'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('olvidé mi PIN permite empezar de nuevo', (tester) async {
    final first = ProviderContainer(
      overrides: [
        mediRepositoryProvider.overrideWithValue(FakeMediRepository()),
      ],
    );
    addTearDown(first.dispose);
    first.read(authProvider.notifier).acceptConsent();
    await first
        .read(authProvider.notifier)
        .saveProfile(const UserProfile(name: 'Ana Torres', birthYear: 1948));
    await first.read(authProvider.notifier).createPin('1234');

    final second = ProviderContainer(
      overrides: [
        mediRepositoryProvider.overrideWithValue(FakeMediRepository()),
      ],
    );
    addTearDown(second.dispose);
    await second.read(authProvider.notifier).load();

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: second, child: const MediAlertApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Olvidé mi PIN'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Borrar y empezar de nuevo'));
    await tester.pumpAndSettle();

    expect(find.text('MediAlert Senior'), findsOneWidget);
    expect(second.read(authProvider).stage, AuthStage.welcome);
    expect(second.read(authProvider).profile, isNull);
  });
}

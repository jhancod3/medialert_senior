import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/auth/auth_controller.dart';
import 'core/utils/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // El estado de acceso se lee antes de dibujar la primera pantalla, para no
  // mostrar «Hoy» durante un instante a quien todavía debe ingresar su PIN.
  final container = ProviderContainer();
  await container.read(authProvider.notifier).load();
  await container.read(notificationServiceProvider).requestPermissions();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MediAlertApp(),
    ),
  );
}

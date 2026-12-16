# MediAlert Senior

Aplicación Flutter de recordatorios de medicinas y citas para adultos mayores.
Los datos se guardan localmente en el teléfono; no requiere internet para usarse.

## Requisitos

- Flutter 3.50 o superior (incluye Dart 3.14).
- Android Studio con un emulador Android 7.0 o superior.
- Java 17.
- Internet solo la primera vez, para descargar las dependencias.

## Cómo ejecutar en una laptop

1. Instalar Flutter y Android Studio.
2. Abrir una terminal dentro de esta carpeta.
3. Ejecutar:

   ```bash
   flutter pub get
   ```

4. Abrir el emulador desde Android Studio (Device Manager).
5. Ejecutar:

   ```bash
   flutter run
   ```

## Generar el APK

```bash
flutter build apk --release
```

El archivo queda en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Para un APK más liviano, solo para celulares modernos:

```bash
flutter build apk --release --split-per-abi
```

Usar el archivo `app-arm64-v8a-release.apk`.

## Datos de la aplicación

- La base de datos es SQLite y vive solo en el dispositivo.
- En la primera ejecución se cargan datos de ejemplo ficticios.
- Para dejar la app vacía: **Ajustes → Borrar mis datos**.
- No hay PIN predefinido. En un dispositivo nuevo se crea el perfil y el PIN en el primer uso.
- Desinstalar la app borra sus datos.

## Alcance actual

Ya funciona:

- Citas: crear, editar y eliminar.
- Medicinas: crear, editar y eliminar con horarios.
- Tomas del día: marcar como tomadas, posponer u omitir.
- Historial de los últimos 14 días.
- Ajustes persistentes.

Todavía no incluye:

- Alarmas y notificaciones reales.
- Lectura en voz alta.
- Vinculación real del cuidador.
- Sincronización con Firebase.

## Estructura importante

```text
lib/          Código de la aplicación
assets/       Imágenes y recursos
test/         Pruebas automatizadas
android/      Proyecto Android
pubspec.yaml  Dependencias de Flutter
```

Las carpetas `build`, `.dart_tool` y `android/.gradle` no se incluyen porque se generan al compilar.

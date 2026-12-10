# guiautomotriz_mobile

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Desarrollo con iPhone físico

Conecta el iPhone y el Mac a la misma red y mantén el backend en ejecución
en el puerto 3000. La IP del Mac puede cambiar al reconectar el Wi-Fi;
puedes pasar la dirección actual sin editar el código:

```bash
MAC_LAN_IP=$(ipconfig getifaddr en0)
flutter run -d 00008130-0000454C3E41001C \
  --dart-define=ENV=development \
  --dart-define=API_BASE_URL="http://${MAC_LAN_IP}:3000/api"
```

`en0` corresponde al Wi-Fi en este Mac. Si usas otra interfaz, consulta su IP
en los ajustes de red. Reinicia la ejecución completa al cambiar
`API_BASE_URL`; hot reload no actualiza los valores de `--dart-define`.

## Mapas en desarrollo web

La versión web carga la API de Google Maps antes de crear cualquier mapa.
Usa una clave con **Maps JavaScript API** habilitada y restricciones HTTP para
los dominios permitidos (incluido `localhost` durante desarrollo):

```bash
flutter run -d chrome --dart-define=GOOGLE_MAPS_WEB_API_KEY=YOUR_WEB_API_KEY
```

La clave de iOS o Android no se reutiliza automáticamente. Si falta la clave o
falla la carga, el mapa muestra una opción de reintento y el radio sigue editable.
Los cambios de `--dart-define` requieren reiniciar la ejecución completa.

## Android release

Release builds default to the production environment so they never point to
the Android emulator host (`10.0.2.2`). For a client delivery, keep the API URL
explicit in the build command:

```bash
flutter build apk --release \
  --dart-define=ENV=production \
  --dart-define=API_BASE_URL=https://api.guiahn.com/api
```

After building, verify the artifact before sharing it:

```bash
unzip -p build/app/outputs/flutter-apk/app-release.apk \
  lib/arm64-v8a/libapp.so | strings | rg --fixed-strings https://api.guiahn.com/api
```

## Instalaciones y primeras aperturas con Meta

GuIAHN usa el App ID `1478798180883312` para producción. Las compilaciones
**Release** solo activan la integración con la configuración explícita descrita
abajo. El SDK oficial registra la instalación, y la app solicita la activación
estándar después de mostrar la primera pantalla. No se implementa Facebook
Login ni se envían compras, correos, teléfonos ni identificadores de publicidad.
La primera apertura que Meta recibe tras una actualización desde una versión sin
SDK no demuestra que el usuario sea nuevo ni que provenga de un anuncio.

### Compilar para distribución

En ambos sistemas, usa el **Identificador de cliente / Client Token** del App ID
de GuIAHN, en Meta Developers → Configuración de la aplicación → Opciones
avanzadas. No es el **App Secret**, ni un token de acceso. No pongas esos archivos
locales ni las claves de firma en Git. Conserva la configuración habitual de
entorno, firma y API del proyecto y usa números de compilación nuevos para las
tiendas.

**Android.** Crea `.meta-app-events-production.local.json` en la raíz de
`mobile` (Git lo ignora):

```json
{
  "META_APP_EVENTS_PROD": true,
  "META_APP_CLIENT_TOKEN": ""
}
```

Completa el Client Token antes de compilar; la configuración activada sin token
detiene la compilación.

```bash
flutter build appbundle --release --dart-define-from-file=.meta-app-events-production.local.json
```

Ejecuta `flutter pub get --enforce-lockfile` antes de compilar un AAB para
regenerar el registro nativo sin cambiar versiones.
Si Windows no permite los enlaces simbólicos, desactiva solo los destinos de
escritorio en la sesión de compilación de Android (`$env:FLUTTER_WINDOWS='false'`
y `$env:FLUTTER_LINUX='false'` en PowerShell). Gradle bloquea releases con el
plugin de compartir sin registrar. Comprueba también el archivo que vas a distribuir:

```bash
python tool/verify_android_share_bundle.py build/app/outputs/bundle/release/app-release.aab
```

La versión de los enlaces de solicitudes usa el número de `pubspec.yaml`.
El mismo enlace HTTPS `https://guiahn.com/s/<token>` abre la ficha de solo
lectura en la app compatible. Tras iniciar sesión, la apertura guarda la solicitud
en **Solicitudes → Compartidas** de la cuenta. Al desactivar el enlace se retira
el acceso desde el historial.
Para generar el AAB con el entorno de producción explícito:

```bash
flutter build appbundle --release --no-pub --dart-define=ENV=production --dart-define=API_BASE_URL=https://api.guiahn.com/api --dart-define-from-file=.meta-app-events-production.local.json
```

Comprueba el código de versión disponible en Play Console antes de distribuir
el archivo; para versiones posteriores usa un número mayor.

El resultado de Android es un `.aab`. Para comprobarlo, usa una pista interna
de Google Play y una cuenta o dispositivo de prueba. No se debe interpretar una
instalación lateral como atribución publicitaria de Google Play.

**iPhone.** Sigue la [guía de compilación del IPA de producción en Mac](docs/qa/ipa-enlaces-produccion.md).
Desde un Mac con Xcode y CocoaPods, copia el ejemplo de
`ios/Flutter/MetaAppEventsSecrets.xcconfig.example` a
`ios/Flutter/MetaAppEventsSecrets.xcconfig` (ignorado por Git) y coloca allí el
Client Token. Con la firma de la app configurada:

```bash
flutter pub get
export GUIAHN_META_PROD_PODS=1
(cd ios && pod install)
flutter build ipa --release --dart-define=ENV=production --dart-define=API_BASE_URL=https://api.guiahn.com/api --dart-define=META_APP_EVENTS_PROD=true
```

El resultado de iOS es un `.ipa`. Prueba la compilación en un iPhone antes de
publicar. Si luego vuelves a compilar sin Meta, quita la configuración local y
ejecuta `pod install` sin las variables de Meta. No uses el lockfile de los pods
opcionales para una compilación que no los habilite.

En ambas plataformas, comprueba **App Install** y **Activate App** en el
[Administrador de eventos de GuIAHN](https://business.facebook.com/events_manager2/list/app/1478798180883312/test_events).
La recepción en Meta no confirma la elegibilidad de una cuenta publicitaria ni
la atribución a una campaña. Antes de publicar, revisa las declaraciones de
[Seguridad de los datos de Google Play](https://support.google.com/googleplay/android-developer/answer/10787469)
y de [privacidad y rastreo de Apple](https://developer.apple.com/app-store/user-privacy-and-data-use/).
No habilites rastreo ni acceso al identificador publicitario en iOS sin revisar
si la estrategia de atribución requiere App Tracking Transparency (ATT).

### Diagnóstico en Debug

El diagnóstico sigue siendo opcional y separado de producción. No habilites
el flag de producción para probar con un App ID de diagnóstico.

1. Crea `.meta-app-events-test.local.json` en la raíz de `mobile`. Git lo ignora.
   Usa el **Identificador de cliente / Client Token** de Meta Developers →
   Configuración de la aplicación → Opciones avanzadas. No uses el secreto de
   la app ni un token de usuario, y no compartas este archivo o la build de prueba.

   ```json
   {
     "META_APP_EVENTS_TEST": true,
     "META_APP_ID": "1478798180883312",
     "META_APP_CLIENT_TOKEN": "REEMPLAZAR_EN_LOCAL"
   }
   ```

   Si se usa una app de prueba de Meta separada para aislar completamente los
   eventos, cambia tanto su App ID como su Client Token y revisa ese origen de
   datos. Una build Debug no aísla por sí sola los datos que se envían al App ID
   publicado de GuIAHN.

2. Android, desde PowerShell con un emulador o teléfono de pruebas:

   ```powershell
   flutter run -d <dispositivo-android> --debug --dart-define-from-file=.meta-app-events-test.local.json
   ```

3. iPhone, desde un Mac con Xcode, firma de desarrollo y la configuración
   local que ya requiere la app:

   ```bash
   (cd ios && GUIAHN_META_TEST_PODS=1 pod install)
   GUIAHN_META_TEST_PODS=1 flutter run -d <iphone> --debug --dart-define-from-file=.meta-app-events-test.local.json
   ```

   Para volver a la configuración habitual, ejecuta `pod install` en `ios/`
   sin `GUIAHN_META_TEST_PODS`. No subas un lockfile con pods de prueba.

4. Usa un dispositivo de pruebas con instalación limpia. En el
   [Administrador de eventos de GuIAHN](https://business.facebook.com/events_manager2/list/app/1478798180883312/test_events),
   abre **Probar eventos**, abre la app y comprueba por plataforma y hora que
   Meta recibió **App Install** y **Activate App**. Si el evento tarda en
   aparecer, revisa también **Información general**. Una instalación de este tipo
   comprueba el envío del SDK, no que una campaña reciba atribución ni que llegue
   la referencia de una instalación descargada de Google Play o App Store.

## Avisos de actualización (iOS y Android)

La app consulta la versión pública de App Store / Google Play al abrirse y al
volver al primer plano. Cuando encuentra una versión más reciente muestra
**Actualizar** (abre la tienda) y **Más tarde**. El recordatorio de una
actualización opcional se repite después de un día. La consulta no bloquea el
arranque ni borra la sesión cuando falla la red o la tienda.

Las actualizaciones son siempre opcionales. **Más tarde** y el botón Atrás
cierran el aviso y permiten seguir usando la app, incluso si la tienda indica
una versión mínima o una actualización crítica. Esos indicadores tampoco
omiten el intervalo de un día entre recordatorios. Si la tienda no abre, se
muestra un error con opción de reintentar o continuar usando la app.

Esto funciona a partir de la primera versión instalada que incluya este código;
no modifica versiones antiguas ya distribuidas. La detección depende de la
ficha pública: las versiones de TestFlight, las pruebas internas de Play y los
APK enviados directamente no sirven como fuente de nuevas versiones. Si la
tienda no proporciona una versión válida, no se impide el acceso.
Google Play se consulta mediante su página pública, con las limitaciones de
disponibilidad documentadas por [upgrader](https://pub.dev/packages/upgrader).

Un cierre nativo anterior al primer frame de Flutter requiere revisar el reporte
de crash de Xcode Organizer / App Store Connect o Android Vitals; el aviso no
corrige ese tipo de cierre por sí mismo.

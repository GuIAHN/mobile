# Generar el IPA de GuIA en la Mac, sin publicarlo

Estos pasos exportan una copia firmada para distribución. No la envían a App Store Connect. Hazlos en la raíz del repositorio **mobile**, en el commit de `testing` que quieras compilar. Si la copia de tu Mac está limpia, puedes actualizarla con `git switch testing` y `git pull --ff-only origin testing`.

## 1. Preparar la Mac y la firma

- Usa Flutter 3.44.6 (versión utilizada al preparar este cambio), Xcode con soporte para iOS y CocoaPods. Abre Xcode una vez para terminar su instalación y comprueba `flutter doctor -v` y `pod --version`.
- En **Xcode → Settings → Accounts** inicia sesión con la cuenta del equipo que distribuye GuIA. Para exportar necesitarás un certificado de distribución Apple con su clave privada y un perfil de aprovisionamiento de App Store para **com.guiahn.automotriz**; puedes usar la firma automática si tu cuenta tiene permiso.
- En el identificador de la app en Apple Developer debe estar habilitada **Associated Domains**. Si usas firma manual y el perfil es anterior a esa capacidad, regenéralo. Si revisas la configuración en Xcode, abre **ios/Runner.xcworkspace** (no el archivo .xcodeproj) y selecciona el target **Runner**. No cambies el identificador de la app.

## 2. Configurar los dos archivos locales

En una Mac nueva crea las copias a partir de los ejemplos. Los comandos conservan los archivos si ya existen:

```sh
test -f ios/Flutter/GoogleMapsSecrets.xcconfig || cp ios/Flutter/GoogleMapsSecrets.xcconfig.example ios/Flutter/GoogleMapsSecrets.xcconfig
test -f ios/Flutter/MetaAppEventsSecrets.xcconfig || cp ios/Flutter/MetaAppEventsSecrets.xcconfig.example ios/Flutter/MetaAppEventsSecrets.xcconfig
```

En el primero configura `GOOGLE_MAPS_API_KEY` con la clave de **Maps SDK for iOS** autorizada para este Bundle ID. En el segundo configura `META_APP_CLIENT_TOKEN` con el **Client Token** de la app de Meta de producción (no el App Secret) y conserva `META_APP_EVENTS_PROD = true` y `META_APP_EVENTS_SWIFT_CONDITION = META_APP_EVENTS_RELEASE`. No subas estos archivos a Git. El proyecto ya incluye el archivo de configuración iOS de Firebase.

## 3. Generar el IPA de producción

```sh
flutter pub get --enforce-lockfile
unset GUIAHN_META_TEST_PODS
export GUIAHN_META_PROD_PODS=1
(cd ios && pod install)
flutter build ipa --release --no-pub \
  --dart-define=ENV=production \
  --dart-define=API_BASE_URL=https://api.guiahn.com/api \
  --dart-define=META_APP_EVENTS_PROD=true
```

Mantén la variable de CocoaPods activa durante la compilación: el archivo de bloqueo base no incluye los pods opcionales de Meta. Para esta exportación no uses `pod install --deployment` ni `--no-codesign`. La versión y el número de compilación se toman de `pubspec.yaml`. El resultado debe ser un **.ipa** nuevo en **build/ios/ipa/**, además del archivo de Xcode en **build/ios/archive/**. Si solo aparece el archivo de Xcode, la exportación firmada no terminó.

## 4. Verificar el IPA exportado

Sustituye la ruta por la del IPA nuevo:

```sh
ipa="/ruta/al/GuIA.ipa"
check="$(mktemp -d)"
ditto -x -k "$ipa" "$check"
app="$check/Payload/Runner.app"
codesign --verify --deep --strict "$app"
codesign -d --entitlements :- "$app" > "$check/entitlements.plist" 2>/dev/null
/usr/libexec/PlistBuddy -c 'Print :application-identifier' "$check/entitlements.plist"
/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.associated-domains' "$check/entitlements.plist"
/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Info.plist"
```

El identificador firmado debe coincidir **completo** con el declarado por [guiahn.com en su archivo de asociación](https://guiahn.com/.well-known/apple-app-site-association); el dominio debe incluir **applinks:guiahn.com**. Para comprobar el comportamiento en un iPhone sin publicar, usa una instalación de desarrollo firmada con esa capacidad, cierra GuIA y toca un enlace activo `https://guiahn.com/s/…` desde Mensajes o Notas. Con GuIA debe mostrar la solicitud compartida; sin GuIA debe abrir la ficha web. Un IPA de distribución de App Store no se instala directamente como una APK.

**Detente después de exportar y verificar:** no uses Transporter ni la opción de subir de Xcode. Referencias: [Flutter: generar el IPA](https://docs.flutter.dev/deployment/ios) y [Apple: Associated Domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains).

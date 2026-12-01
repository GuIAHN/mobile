# Fase 7: validación conjunta de la app

Fecha: 13 de noviembre de 2026, America/Caracas. Alcance: app móvil y su contrato con el backend local; panel web fuera del alcance.

## Resultado

- **1141 pruebas móviles aprobadas** en la regresión completa. Las tres pruebas HTTP se omiten en esa ejecución normal y se ejecutan por separado con su entorno real.
- **3 recorridos Flutter–API aprobados**, sin respuestas HTTP simuladas.
- **2400 pruebas del backend aprobadas**: 1629 unitarias, 208 de integración y 563 HTTP/WebSocket, estas últimas en 27 procesos de suite independientes.
- Tras el ajuste final de contraste, **29 pruebas dirigidas de UI/chat aprobadas**, incluyendo los ocho casos adicionales en horizontal.
- `flutter analyze --no-pub` sin incidencias; auditoría de **550 archivos Dart** sin hallazgos; `git diff --check` limpio.
- Compilaciones finales aprobadas: **iOS Simulator debug** y **Android ARM64 debug**. Arranque de la app comprobado en iPhone SE de tercera generación, iOS 18.3, con el diálogo nativo de permisos de notificaciones visible.
- La aceptación en teléfonos físicos y el ambiente remoto permanece pendiente en la lista final. La fase no se declara cerrada para publicación mientras falte esa aceptación.

Evidencia local de la ejecución conjunta: `/tmp/guia-phase7-release-check/summary.json`, resultados JSON de cada suite y `flutter-api.log`. Regresión móvil: `/tmp/guia-phase7-mobile-full.log`; UI final: `/tmp/guia-phase7-ui-final.log`; compilaciones: `/tmp/guia-phase7-ios-build-final.log` y `/tmp/guia-phase7-android-build-final.log`. Capturas: `/tmp/guia-phase7-qa/`. Son artefactos temporales; el ejecutor permite regenerarlos en otra carpeta con `--output`.

## Entorno y trazabilidad

- App: `1.0.10+13`, referencia Git `3d05a4243686c7a75f072b73d3870acdf84af3f3`.
- Backend: `0.0.1`, referencia Git `0b0850291bfeba79c0d4d47d2b0753111c0a6696`.
- Ambos árboles tienen cambios locales previos: las referencias Git no representan por sí solas el código probado.
- SHA-256 del contenido de `lib/**/*.dart`, `pubspec.yaml` y `pubspec.lock`, en orden de ruta y separados por NUL: `8b5ec548a933c9b826ea525fa6de75e53278583f8de4906c08c51166031dc64b`.
- SHA-256 equivalente de `backend/src/**/*.ts`, migraciones SQL, schema Prisma, package.json y package-lock.json: `fdb74a455f17823eceb68e6c683d5a5f7390331333abac0f23ce5076b7b7cf03`.
- Flutter `3.44.9`, Dart `3.12.2`. Backend ejecutado con las versiones de su lockfile.
- PostgreSQL/PostGIS, MongoDB en replica set y Redis temporales, en puertos exclusivos `15432`, `27027` y `16379`. API de QA: `127.0.0.1:3407`.
- Las 49 migraciones se aplican desde cero a `guia_phase7`, hasta `20261112120100_offers_seller_fk_validate`. No se modifican las migraciones ni las bases del ambiente habitual.
- Envíos externos simulados. El API local de QA incluye los procesadores necesarios para persistir contactos y reseñas; el seguimiento de contacto responde 202 y no significa que su cola ya terminó.

## Cobertura ejecutada

| Área | Comprobaciones |
| --- | --- |
| Solicitud y cotización | Editar detalles/fotos después de cotizar, comparar la versión cotizada con la actual, conservar el aviso al cambiar solo marca/nota y renovarlo al enviar precio explícito, incluso el mismo precio. |
| Compra | `expectedTotal` incluye envío; rechazar un precio desactualizado, exigir confirmación nueva, evitar doble compra y conservar los importes ante carreras entre compra y edición. |
| Fotos | Cero/cinco/sexta, tipo/tamaño inválidos, 429, propiedad de URL, fotos ya asociadas, retiro/restauración y límite histórico de veinte. Los borradores pendientes o fallidos no publican listas parciales. |
| Perfiles | Alta de segundo perfil sin cambiar el activo, taller pendiente, cambio de access token conservando refresh, respuestas tardías, simultaneidad con refresh, aislamiento de datos y notificaciones de otro perfil. |
| Reputación | Una misma cuenta recibe una reseña de compra en STORE y otra de contacto en MECHANIC; listas y valoración propia conservan cada canal. El test espera la persistencia del contacto y publica la reseña una sola vez. |
| Vendedores | Duplicados sin distinguir mayúsculas, límite de cincuenta, vendedor eliminado/inválido, preferencia por teléfono, reasignación frente a compra y ausencia de estos datos en el API del comprador. |
| Métricas | Ventas entregadas por fecha de entrega, envío excluido, cero ventas, eliminados y «Sin vendedor». El recorrido Flutter–API concilia 50 USD del vendedor y 30 USD sin vendedor: 62,5 % y 37,5 %. Orden y porcentajes son del servidor. |
| Mes de Caracas | Pruebas del backend sobre el límite UTC−4, contadores mensuales y clave de caché del Home. El móvil no calcula el bono. |
| UI | Estados de carga/error/vacío/datos, 320/375/430 dp, texto al 200 %, áreas seguras y movimiento reducido. Casos adicionales en horizontal 640×320 y 850×390, con desplazamiento, cierre y objetivos táctiles de 48 dp. |

Las pruebas de dos contextos/dispositivos se automatizan con sesiones y credenciales independientes; esto no sustituye la aceptación en dos teléfonos físicos.

## Ajustes y hallazgos

- En el modal de oferta, vehículo y tipo de repuesto usan `AppColors.textPrimary` para cumplir contraste sobre el fondo claro. Se conservan fuente, escala, espaciado y paleta globales. Las pruebas comprueban contraste del texto visible y objetivos táctiles.
- Las pruebas HTTP heredadas `search` y `users` pasaron aisladas después de fallar dentro de una ejecución conjunta. El ejecutor separa cada suite HTTP en su propio proceso, además de usar bases desechables. Se conserva la evidencia del fallo conjunto; no se atribuye a un defecto del front.
- Se instaló la dependencia de pruebas WebSocket ya declarada y se alineó `node_modules` con el lockfile, sin editar los archivos de paquetes del backend.
- iOS Simulator: se restauró el binario de Google Maps que faltaba desde la caché local de la misma versión `9.4.0`. No se cambió la versión del pod ni el proyecto Xcode.
- Android: la compilación utiliza el JDK 17 instalado mediante `JAVA_HOME` para ese comando. Java 25 fallaba al iniciar Gradle. No se cambió el Java global.
- Se mantienen los botones blancos sobre naranja aprobados en el sistema visual. Esa combinación para texto pequeño conserva la limitación de contraste ya existente; esta fase no cambia la paleta global.

## Cómo repetir las comprobaciones

Requisitos: Docker en ejecución, imágenes `postgis/postgis:16-3.4`, `mongo:7` y `redis:7`, dependencias del backend instaladas desde su lockfile y cliente Prisma generado, Flutter configurado y los cuatro puertos de QA libres.

Desde la raíz móvil:

```sh
python3 tool/phase7/run_api_qa.py --backend-suites
```

El comando crea contenedores propios, aplica migraciones, ejecuta las suites unitarias/de integración/HTTP del backend, prepara cuentas ficticias y verifica los datasources reales de Flutter por HTTP. No simula respuestas de la API. Solo reemplaza el almacenamiento de credenciales del dispositivo por memoria.

Para repetir solo el recorrido Flutter–API:

```sh
python3 tool/phase7/run_api_qa.py
```

Para diagnosticar una suite HTTP concreta:

```sh
python3 tool/phase7/run_api_qa.py --e2e-pattern='search.e2e|users.e2e'
```

Se puede indicar `--backend`, `--flutter` y `--output`. El comando imprime la carpeta de evidencias y escribe `summary.json` con los códigos de salida. Si un puerto está ocupado se detiene sin reutilizar su servicio. Al terminar, incluso ante un error, cierra su API, elimina únicamente sus contenedores y borra las cuentas, credenciales e imágenes temporales junto con sus bases y directorio de ejecución.

Las pruebas HTTP de Flutter se omiten explícitamente en `flutter test` normal: requieren `PHASE7_FIXTURE_PATH` y rechazan cualquier URL diferente de `http://127.0.0.1:3407/api/`. El ejecutor las habilita con sus propios datos.

```sh
flutter test --no-pub
flutter analyze --no-pub
python3 tool/audit_architecture.py --check
```

Las capturas pueden regenerarse con el mecanismo de QA existente: `SPRINT1_QA_DIR` indica la carpeta de salida. La fuente de `test/fixtures/fonts/` se carga sin red; opcionalmente se puede sustituir con `HankenGrotesk.ttf` en esa carpeta. Luego ejecutar `test/qa/phase7_accessibility_test.dart` y las pruebas de UI de fases anteriores. La fuente real se utilizó en las capturas revisadas.

## Aceptación física pendiente

Estas casillas requieren teléfonos y servicios reales. No se marcan aprobadas mediante mocks, capturas o compilaciones.

- [ ] **iOS y Android:** desde Cámara y Galería subir cinco fotos de solicitud y cinco de oferta; denegar/autorizar permisos; retirar, restaurar y cambiar portada. Confirmar las imágenes tras cerrar y abrir la app.
- [ ] **Dos teléfonos:** elegir vendedores distintos con la misma cuenta, eliminar uno desde el otro teléfono y comprobar el aviso y la recuperación sin duplicar operaciones.
- [ ] **Notificaciones reales:** recibir cambios de solicitud/oferta con la app abierta, en segundo plano y cerrada; entrar a otro perfil, cancelar el cambio y repetir aceptándolo. Confirmar que no aparece información del perfil anterior.
- [ ] **Conectividad:** editar y comprar con conexión interrumpida, recuperar la red y comprobar el estado real. Cambiar de perfil mientras el otro teléfono modifica la cuenta.
- [ ] **Accesibilidad del sistema:** VoiceOver y TalkBack, texto máximo, orientación horizontal y vertical, teclado abierto/cerrado, navegación atrás y orden de lectura.
- [ ] **Ambiente de aceptación:** conciliar las cifras con ventas entregadas conocidas y registrar versión de app/backend/migraciones de ese ambiente. Esta ejecución usa bases locales nuevas, no certifica el despliegue remoto.

La compilación iOS para simulador y Android ARM64 y las pruebas automatizadas complementan esta aceptación; no sustituyen cámara física, APNs/FCM ni lectores de pantalla del sistema.

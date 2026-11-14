# Revisión de arquitectura de perfiles y fotos

Referencia: `ARCHITECTURE.md`. Alcance: alta del segundo perfil, selector y cambio
de perfil, navegación de notificaciones entre perfiles y carga de fotos usada
por los formularios de solicitudes y ofertas.

## Desvíos corregidos

- El formulario de alta consultaba el repositorio y coordinaba la creación desde
  el widget. Ahora la UI consume `ProfileCreationController`; la validación, la
  recuperación de reintentos y la creación pasan por un caso de uso.
- El repositorio de perfiles realizaba solicitudes y serializaba parámetros.
  Ahora delega en `ProfilesRemoteDataSource` y traduce errores a `Failure`.
- El selector consultaba directamente el repositorio. Ahora consume estado
  asíncrono de un Provider y un caso de uso.
- El formulario dependía directamente de catálogos de otras features. Ahora usa
  un contrato en `shared/profile_setup`, compuesto explícitamente desde la raíz.
- La coordinación de notificaciones estaba dentro de una feature, importaba
  otras features y consultaba HTTP directamente. Ahora vive en `core` y obtiene
  el perfil de una conversación mediante caso de uso y repositorio de chat.
- Los widgets de fotos accedían al cliente de red. Ahora usan Provider → UseCase
  → Repository → RemoteDataSource. Se conserva el aislamiento de transporte por
  perfil, el borrador, los reintentos y los errores de cuota de carga.

El dominio nuevo no depende de Flutter, Dio ni JSON. Los borradores de alta
copian las colecciones para impedir cambios mientras una operación está pendiente.
Una respuesta tardía no actualiza la cuenta si la sesión cambió o el controlador
fue descartado.

## Evidencia y límites

Las pruebas cubren recuperación de una creación ya confirmada en el servidor,
validaciones, conservación del perfil activo, respuestas tardías, navegación
entre perfiles, selección del destino de las fotos y traducción de errores de
cuota. Las pruebas de widgets conservan carga, error, vacío y datos, texto al
200 %, áreas seguras y teléfonos de 320/430 dp.

Los controles de arquitectura protegen el flujo nuevo y los contratos compartidos.
La suite completa detecta regresiones; su resultado no demuestra por sí solo
conformidad arquitectónica global. La lista de pruebas manuales y el resultado
de la última suite están en `pruebas-fases-2-y-3.md`.

## Segunda revisión: componentes reutilizados y consultas de chat

- `StoreCatalogStep`, `StoreSummaryStep` y la selección de catálogo se movieron a
  `shared/profile_setup`. Los widgets reciben datos y reintentos mediante
  `CatalogSelectionScope`; no importan features ni consultan sus providers.
- `Brand`, `Category` y `CategoryNode` tienen una única definición en
  `core/domain/entities`, con exports compatibles desde sus rutas anteriores.
  La raíz integra los catálogos de forma diferida: instalar el contrato no
  solicita datos hasta que se presenta un selector.
- Los bindings de auth y chat se movieron a `core/di`. Se mantienen las mismas
  identidades públicas de providers y dependencias de sesión/perfil.
- La bandeja, paginación, último mensaje, detalle y apertura del chat usan casos
  de uso. Las pantallas de chat ya no consultan `chatRepositoryProvider`.
- El estado de fotos recibe fallos de dominio y dejó de interpretar errores de
  transporte. La prueba integrada conserva la traducción del error de cuota
  desde data hasta el borrador.
- Los controles de arquitectura ahora incluyen los componentes reutilizados,
  las consultas de chat, los bindings y el estado de fotos.

Se conserva la apariencia y el comportamiento de los selectores. Las pruebas
incluyen carga, error recuperable, vacío, selección, exclusión de categorías
catch-all, texto ampliado y pantallas pequeñas y grandes.

## Deuda del resto del proyecto

El barrido estático todavía registra **58 imports entre features en 30 archivos**
y **18 imports de data desde presentation en 8 archivos**. El detalle con rutas
está en [pendientes-arquitectura.md](pendientes-arquitectura.md). Hay también
operaciones anteriores de `AuthNotifier` que consultan el repositorio sin un
caso de uso específico; no forman parte del flujo de creación/cambio de perfil
corregido.

No se declara conformidad estricta del repositorio completo. La deuda del
inventario requiere una migración por flujos; las pruebas en verde no la
eliminan. Tampoco se amplía el alcance funcional de la fase 4: las reseñas separadas están implementadas en el front y conservan su validación manual pendiente.

## Verificación de la segunda revisión

- `flutter test --no-pub`: **1007 pruebas aprobadas**.
- `flutter analyze --no-pub`: sin avisos.
- `git diff --check`: sin errores.
- Las 29 pruebas de selectores y segundo perfil pasan con la fuente real;
  se inspeccionaron capturas de teléfonos de 320/430 dp con texto al 200 %.
- Se conservaron las pruebas de carga, error recuperable, vacío, selección,
  sesiones y cambios de perfil. La apariencia no se rediseñó durante esta revisión.

## Fase 4: objetivo de reputación explícito

La lista pública, la valoración propia, las rutas y los contratos de feedback
incluyen el perfil del receptor mediante tipos compartidos en `core/domain`.
Los bindings se movieron a `core/di/review_dependencies.dart` y la lectura de
valoración propia usa un caso de uso. La separación se verifica con el mismo
usuario en ambos perfiles, paginación de uno sin alterar el otro y respuestas
tardías. La eliminación conserva el alcance de cuenta completa.

Suite completa de esta entrega: 1048 pruebas aprobadas. El barrido de deuda
heredada sigue en `pendientes-arquitectura.md`; esta entrega no certifica la
arquitectura del repositorio completo.


## Auditoría global posterior a la fase 5 — 13 de noviembre de 2026

El alcance se amplió a los 483 archivos Dart de `lib/`, incluidos `core/`,
`shared/` y todas las features. El inventario reproducible se genera con
`python3 tool/audit_architecture.py`; no aplica una lista de excepciones para
ocultar dependencias existentes. Véase `pendientes-arquitectura.md` para las
referencias y líneas actuales.

Se corrigieron dos enums de dominio que importaban Flutter y propagaban esa
dependencia indirectamente. `OfferStatus` y `PartType` conservan sus valores,
parseo y etiquetas; sus iconos y colores viven ahora en extensiones de
`core/theme/`. Se corrigieron 27 rutas relativas a archivos internos y se
eliminaron la importación de Flutter desde el datasource de auth y la
dependencia de `shared/maintenance_page` hacia auth. La operación de reintento
se recibe mediante un callback compuesto en la raíz; la detección web usa la
misma constante de compilación que el SDK local, sin importar Flutter en data.

La nueva prueba `global_domain_boundaries_test.dart` inspecciona todas las
raíces de dominio y recorre sus dependencias indirectas, evitando que el
problema se esconda detrás de un archivo de core o de un export.

Resultado: 0 dependencias directas o indirectas de dominio hacia Flutter/UI/data,
0 imports directos de Flutter desde data, 0 dependencias de shared hacia
features y 0 referencias internas inexistentes. Permanecen 58 referencias
entre features en 30 archivos y 36 imports de infraestructura desde
presentation en 14 archivos. Además, el inventario marca 18 referencias de
core hacia features fuera de los directorios explícitos de composición para
revisión contextual y 7 llamadas de repositorio desde presentation que omiten
el caso de uso. Los recuentos pueden solaparse; no deben sumarse como defectos
independientes. No se declara conformidad total del repositorio.

Validación sobre el código final: suite completa de **1107 pruebas aprobadas**,
`flutter analyze --no-pub` sin incidencias y `git diff --check` limpio. La
comprobación global cubre estructura, dependencias y regresiones automatizadas;
no equivale a recorrer manualmente todas las pantallas ni a auditar el servidor.

## Corrección de los pendientes globales

Se completó la corrección del inventario anterior. El barrido actual está en
`pendientes-arquitectura.md` y todas sus categorías están en cero, sin baselines
ni excepciones por archivo. Se extrajeron los bindings de infraestructura a
`core/di/`, se completaron los casos de uso de búsquedas paginadas, dashboards,
recordatorios, registro de vehículos, operaciones de auth y memoria local.

La composición de navegación y perfil agregado quedó en la raíz. Catálogos,
selectores de vehículos, entidades y componentes visuales usados por varias
features tienen una implementación compartida canónica. La lectura y las
acciones de cuenta usan contratos de sesión compuestos con auth, manteniendo
las mismas credenciales y el aislamiento de perfil. No se cambió el contrato
HTTP del backend.

Las invalidaciones entre features se sustituyeron por intenciones tipadas,
conectadas a las consultas concretas en la composición del perfil. Se conserva
la prueba que exige recargar compras, recordatorios y directorio tras publicar
una valoración. Se añadieron pruebas para verificar que la composición no
consulta datos al instalarse, que solo recarga las áreas afectadas y que los
eventos no se comparten entre ámbitos de perfil.

Validación final: **1110 pruebas de la suite completa aprobadas**, analizador
sin incidencias y comprobación de diff limpia. Las pruebas globales de frontera
son obligatorias; el comando del inventario dispone de `--check` para fallar si
reaparece deuda estructural. La validación manual con dispositivos y backend
real sigue formando parte de la fase 7.

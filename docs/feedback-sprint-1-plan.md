# Plan de integración del feedback del sprint 1 y las HU 007 y 008

Fecha de revisión: 12 de noviembre de 2026. Estado: fases 1 y 2 implementadas en la app. La fase 0 sigue parcial; las fases 3 a 7 continúan pendientes. La validación con API desplegada y dispositivos reales permanece en la fase 7.

Este plan compara el resumen de backend entregado por el usuario con el código de la app y los commits remotos. El trabajo se organiza en entregas verificables: primero proteger las compras y corregir la edición, después completar ofertas y fotografías, y finalmente incorporar perfiles y vendedores. La integración anterior se reutiliza; no se vuelve a desarrollar cantidad, precio unitario, galería de solicitudes ni nivel profesional de mecánicos.

## Base verificada

| Componente | Referencia | Observación |
| --- | --- | --- |
| Backend a integrar | `origin/develop` en `0b0850291bfeba79c0d4d47d2b0753111c0a6696` | Referencia confirmada contra GitHub por SSH. |
| Backend en main | `origin/main` en `4fccee0` | No contiene ninguno de los cinco commits nuevos de la tabla siguiente. No equivale a una comprobación del despliegue. |
| Backend del checkout local | `develop` en `0b08502` | Actualizado por el usuario después de la revisión inicial. Se confirmó que HEAD coincide con `origin/develop` y que los contratos nuevos están presentes localmente. |
| App revisada | `testing` en `3d05a42` | Referencia remota confirmada. `origin/main` está en `9ea0c5c`. |
| Panel web | Gitlink `frontend` en `729ff4c`, carpeta local vacía | Se pueden especificar sus tareas por contrato; su implementación actual no se pudo revisar. |

Se preservaron los cambios locales existentes: `pubspec.yaml` en la app y `backend/README.md` y `backend/package.json` en el backend. El usuario actualizó el checkout del backend; durante esta revisión no se ejecutaron pulls, cambios de rama, migraciones ni despliegues. La actualización del código no confirma que las migraciones estén aplicadas ni que la API desplegada use esta versión.

### Commits nuevos revisados

| Commit | Fecha | Impacto para la integración |
| --- | --- | --- |
| `7bd5367` | 8 de noviembre | HU 007: una cuenta con tienda y taller, cambio de perfil, reseñas separadas y chats según perfil. |
| `ebfe81c` | 10 de noviembre | Corrige HU 007: switch devuelve solo access token, conserva refresh token y protege concurrencia. Añade límites y ajustes al monitoreo administrativo. |
| `1ba8b53` | 10 de noviembre | Añade `expectedTotal` y `OFFER_PRICE_CHANGED`, límites monetarios y de cargas, y mes de Caracas en la clave de caché del Home. |
| `d96162b` | 11 de noviembre | Edición después de cotizaciones, versiones e historial de fotos de solicitudes, snapshots de lo cotizado, cinco fotos por oferta y nuevas notificaciones. |
| `0b08502` | 11 de noviembre | HU 008: vendedores internos, asignación antes de la compra y métrica M-T14. |

Fuentes técnicas del backend: `backend/architecture_walkthrough.md`, especialmente Flexible quoting, One account a store and a workshop y Sellers of a store; DTO, controladores, servicios y repositorios de esos módulos en la referencia indicada.

## Diferencias detectadas al iniciar la revisión

La tabla documenta la app base `3d05a42`; el avance posterior se registra en la entrega y las casillas de cada fase.

| Tema | Estado al iniciar | Alcance identificado |
| --- | --- | --- |
| Edición de solicitudes | `chat_thread_detail_page.dart` exige `quotesCount == 0`. El mensaje de `RequestNotEditableFailure` todavía menciona cotizaciones. | Permitir editar con cotizaciones mientras la solicitud siga abierta y vigente. |
| Compra | `ChatRemoteDataSource.buyOffer` hace POST sin cuerpo. | Propagar el total confirmado por el comprador y tratar el conflicto de precio. |
| Oferta de tienda | El transporte y el diálogo usan una sola `photoPath` y `sparePhotoUrl`. | Lista de fotos, editor completo y distinción entre campos omitidos y campos eliminados. |
| Versiones y trazabilidad | No se encontraron `contentVersion`, `quotedRequest` ni `requestChangedSinceQuote` en los contratos móviles. | Modelar y presentar las versiones sin invalidar cotizaciones por cuenta del cliente. |
| Notificaciones | No hay tratamiento explícito de `offer.request_changed`; el fallback de `searchRequestId` apunta a compras. | Abrir el chat o la operación del lado correcto y recargar datos. |
| Perfiles | `User` y `UserModel` conservan un rol, sin resumen `profiles`. | Incorporar perfiles disponibles, switch y creación del segundo perfil. |
| Estado de sesión | `session_state_coordinator.dart` observa usuario y estado de autenticación, sin incluir el perfil. | Evitar que solicitudes, chats y métricas de tienda aparezcan al actuar como taller, o viceversa. |
| Reseñas | Las consultas no envían `profile=STORE\|MECHANIC`. | Separar consultas y cachés por el perfil del proveedor reseñado. |
| Vendedores | No hay modelos, rutas ni asociación local de vendedor. | Gestión, selección para este teléfono y asignación manual a ofertas. |
| Dashboard | `StoreDashboardView` selecciona métricas por ID y no incluye M-T14. | Construir la sección móvil de ventas por vendedor; no aparecerá automáticamente. |

## Primera entrega implementada

Alcance: fase 1 y los contratos mínimos de la fase 0. La fase 0 completa sigue pendiente porque incluye perfiles, vendedores, snapshots y otros errores de entregas posteriores.

- Cada compra exige `expectedTotal` desde el caso de uso hasta el POST. Cabecera, confirmación y envío usan el mismo total, con delivery una sola vez. El importe queda capturado antes de abrir la confirmación y no cambia aunque llegue una actualización en segundo plano. Los importes ausentes o no finitos no habilitan compras.
- `OFFER_PRICE_CHANGED` conserva `totalCost` en el error de dominio. La app detiene la compra, recarga el detalle, muestra el total actualizado y exige otra confirmación. Si falla la lectura, conserva una acción para actualizar; esa acción nunca reenvía la compra. Se impiden envíos duplicados mientras se confirma o compra.
- Las solicitudes abiertas y vigentes permiten editar descripción y fotos aunque tengan cotizaciones. Vehículo, categoría, cantidad y radio siguen inmutables. Compras, cierres y vencimientos bloquean la edición; el servidor vuelve a validar al guardar.
- Los modelos y ambos mapeos de solicitudes leen `contentVersion` y `contentUpdatedAt`. Las respuestas anteriores usan versión 1 y fecha nula. La app no incrementa versiones ni simula notificaciones.
- `PHOTO_HISTORY_FULL` explica las veinte fotos distintas acumuladas y conserva el borrador. El editor permite restaurar las fotos retiradas durante esa edición con las mismas URLs y en su orden original, sin otra carga. Las miniaturas permiten identificar qué se restaura; se mantienen cinco fotos activas como máximo.
- Volver a la descripción y fotos iniciales deshabilita Guardar y evita un PATCH sin cambios efectivos. Los errores permanecen dentro del contenido desplazable y se llevan a la vista. La tarjeta de oferta del chat también puede desplazarse si el texto ampliado excede el espacio disponible.

Validación: `flutter analyze --no-pub` sin incidencias y suite completa `flutter test --no-pub --reporter expanded` con **878 pruebas aprobadas**. Además, doce pruebas visuales pasaron con generación de capturas temporales en `/tmp/guia-phase1-qa`. Se cubren contratos, concurrencia de precio, reintentos de lectura, bloqueo después de compra/cierre/vencimiento, restauración y guardados sin cambios. Se comprobaron estados de carga, error y datos del aviso de precio y el estado sin fotos activas con restauración. Se revisaron capturas con Hanken Grotesk real a 320 y 430 px, texto al doble, movimiento reducido, áreas seguras y controles de al menos 48 dp. Los avisos nuevos usan texto oscuro o `errorInk` sobre superficie clara. Se conserva la regla vigente de botones naranja con texto blanco; su contraste aproximado de 3,4:1 para texto pequeño sigue siendo una limitación del sistema actual.

Pendiente de validación conjunta: API desplegada y sus migraciones, compras y ediciones reales en un ambiente de prueba, cámara/galería, TalkBack y VoiceOver en dispositivos iOS y Android. La restauración es del borrador actual; no se añadió una biblioteca histórica entre sesiones porque el API revisado solo expone las fotos activas.

## Corrección del chat de tienda tras la primera entrega

Se corrigieron los tres problemas reportados con las capturas IMG_0691 e IMG_0692:

- Al abrir o continuar un chat, la tienda consulta el detalle de la solicitud usando `searchRequestId`, sin confundirlo con `offerId`. El API actual de chat no incluye las fotos del cliente; se reutiliza el endpoint existente de detalle de tienda, sin requerir cambios del backend.
- La portada del chat pertenece a la solicitud y abre las cinco fotos en el visor con controles de siguiente, anterior y zoom. El acceso queda únicamente en la miniatura, según la preferencia del usuario; se retiró el botón duplicado. Carga, error con reintento y solicitud sin fotos tienen estados explícitos y permiten seguir escribiendo.
- Las miniaturas de las listas usan la primera foto disponible y normalizan las rutas relativas y URLs de localhost con el host del API, igual que la galería. El visor de la miniatura recibe esa misma URL accesible.
- El compositor queda fuera del área desplazable y al borde inferior. Se eliminó la distribución `Flexible` que reservaba espacio sin usar y dejaba el input a media pantalla. El contenido de la oferta conserva desplazamiento y se limita al espacio disponible después de reservar el compositor. El placeholder ocupa una línea, aunque los mensajes permiten hasta cuatro.

Pruebas específicas: apertura de un chat desde cero con cinco fotos, navegación hasta la quinta, acceso desde portada, reintento tras error, ausencia de fotos, portada real con respuesta HTTP de imagen simulada y posición del compositor antes, durante y después del teclado a 320 y 430 px y texto de 1× y 2×. Se revisaron capturas con la fuente real y áreas seguras. La suite completa final aprobó **888 pruebas** y `flutter analyze --no-pub` quedó sin incidencias. La comprobación en el iPhone físico sigue pendiente.

## Fase 0 Contratos y preparación de la integración

Prioridad alta. Es la base del resto de las fases.

- [ ] Añadir a entidades, modelos, repositorios y casos de uso los campos de versiones, snapshots, galerías de oferta, vendedores y resumen de perfiles. Las respuestas antiguas deben seguir siendo legibles.
- [ ] Añadir errores de dominio para `PHOTO_HISTORY_FULL`, `UPLOAD_RATE_LIMITED`, `OFFER_PRICE_CHANGED` y los cuatro errores `SELLER_*`. Conservar el `reason` y datos útiles del error, como `totalCost` en el conflicto de precio.
- [ ] Definir una separación explícita entre identidad de cuenta y contexto de perfil. Incluir perfil en las claves de caché que lo necesitan y descartar respuestas tardías de consultas del perfil anterior.
- [ ] Preparar fixtures de consumidor, mecánico, tienda, taller y cuenta con ambos perfiles, con y sin aprobación y verificación del taller.
- [ ] Confirmar la API de integración y sus migraciones. El commit de QA reescribe migraciones que aún no estaban publicadas: revisar el historial del ambiente antes de aplicarlas, sin restablecer bases de datos automáticamente.

Salida: contratos y errores probados, con una matriz de compatibilidad entre la versión anterior y el backend nuevo. Ningún estado desconocido debe conceder acciones o permisos por defecto.

## Fase 1 Compras protegidas y edición con cotizaciones

Prioridad alta. Es la primera entrega funcional recomendada.

- [x] Propagar `expectedTotal` desde el importe que el usuario confirma hasta `POST /offers/:id/buy`, atravesando caso de uso, repositorio y datasource. Incluir el envío una sola vez.
- [x] Ante `409 OFFER_PRICE_CHANGED`, detener la compra, recargar la oferta y presentar el total nuevo. Exigir una nueva confirmación; no reintentar automáticamente ni sustituir silenciosamente el importe confirmado por el último del servidor.
- [x] Quitar la restricción local de cero cotizaciones para editar solicitudes y actualizar el mensaje del 409. Mantener propiedad, apertura, vigencia y bloqueo después de la compra.
- [x] Conservar inmutables vehículo, categoría, cantidad y radio. Leer `contentVersion` y `contentUpdatedAt` de las respuestas.
- [x] Tratar `PHOTO_HISTORY_FULL` como límite de veinte fotos distintas acumuladas, no como límite de cinco fotos activas. Eliminar una foto no libera espacio histórico.
- [x] Permitir deshacer la retirada de fotos conocidas durante la edición, conservando sus URLs y sin volver a subirlas. Si no hay cambios efectivos, evitar escrituras innecesarias; el servidor decide si la versión cambia y si se notifica.

Criterios de cierre: una solicitud con cotizaciones puede editarse; una comprada, cerrada o vencida no. Una recotización que cambia el total entre la confirmación y el POST nunca se acepta sin otra confirmación del comprador. Cambiar fotos, marca o mensaje no bloquea por sí solo una compra.

## Fase 2 Ofertas completas fotografías y trazabilidad

Depende de los contratos de la fase 0 y complementa la fase 1.

- [x] Reutilizar el editor y controlador de fotografías con el uploader de ofertas. Admitir cero a cinco fotos, cámara y galería, miniaturas, portada, retirada, carga individual y reintento sin duplicar las cargas exitosas.
- [x] Crear y actualizar con `sparePhotoUrls`. En PATCH, omitir el campo conserva las fotos y enviar `[]` las elimina todas. Nunca enviar simultáneamente el campo singular y el plural.
- [x] Mantener validación de contenido y 5 MB por imagen. Manejar 429 en cargas de solicitudes y ofertas: conservar el borrador y las imágenes listas, informar del límite y evitar bucles de reintento. La cuota es de sesenta cargas por hora por usuario y bucket.
- [x] Incorporar un editor de oferta con precio unitario, marca, fotos, delivery y mensaje. Extender la cotización de INQUIRY para editar también una cotización ya enviada. Precargar los valores vigentes y enviar solo los campos editados.
- [x] No incluir precio al cambiar únicamente fotos, marca o mensaje: el backend interpreta la presencia de precio como recotización y actualiza el snapshot de la solicitud.
- [x] Mostrar la galería completa de la oferta en comparación y detalle de chat. Mantener portada en las listas de compras, ventas y conversaciones, como establece el contrato retrocompatible.
- [x] Mostrar al consumidor “Cotizado antes de tu último cambio” y a la tienda “El cliente cambió la solicitud; revisa tu cotización” cuando `requestChangedSinceQuote` sea verdadero. La oferta continúa vigente y comprable.
- [x] En el detalle de tienda, presentar una comparación de solo lectura entre `quotedRequest` y el contenido actual. Al recotizar con precio, recargar la respuesta del servidor y la marca; cambiar únicamente fotos o marca de la oferta no debe limpiarla localmente.
- [x] Añadir `offer.request_changed` al ruteo y a la invalidación de detalle, bandejas y conversación, tanto desde push como con la app abierta. Preferir `conversationId` cuando está disponible; no confundir `offerId` con el ID de chat.
- [x] Al abrir un aviso `offer.updated`, refrescar la oferta y mostrar lo que cambió antes de ofrecer la compra.

Criterios de cierre: galerías completas de ambos lados, edición de ofertas hasta las restricciones del servidor, snapshots conservados y avisos correctos. Una compra concurrente con la edición devuelve el conflicto correspondiente sin que la app muestre un guardado inexistente.

### Implementación y validación de la fase 2

- En el chat de tienda, **Cotizar** permite seleccionar de cero a cinco fotos. Una cotización enviada muestra **Editar oferta** cuando la solicitud está abierta y vigente y el backend permite editarla. El formulario precarga precio por unidad, delivery, marca, nota y fotos; permite retirar/restaurar fotos sin volver a cargar las que ya están listas. La nota se limita a 280 caracteres y una nota existente no se puede vaciar, conforme al DTO actual.
- El controlador compartido valida JPEG/PNG/WebP y 5 MB. Los uploads de oferta usan `/upload/offers`; se publica `sparePhotoUrls` con las URLs listas. No se guarda un conjunto parcial, no se mezclan singular y plural y no se duplican las cargas exitosas al reintentar. Un 429 muestra el límite de sesenta cargas por hora y conserva el borrador, sin reintentos automáticos.
- El PATCH incluye solo cambios efectivos: fotos omitidas se conservan, `[]` las elimina, marca vacía permite retirarla y delivery vacío representa retiro en tienda. Una edición de fotos, marca o nota omite precio. Cuando la solicitud cambió, el botón **Confirmar precio**, sin checkbox y visible al guardar sin otros cambios, permite recotizar explícitamente con el mismo precio. **Editar oferta** se abre desde el enlace del encabezado del chat, sin icono ni botón dentro del card. No se incrementan versiones ni se limpia la marca de cambio por cuenta del cliente.
- El guardado se realiza dentro del editor: un fallo mantiene el contenido; un conflicto de estado bloquea nuevos envíos y recarga la operación. El envío pendiente deshabilita guardar y cerrar. El éxito recarga oferta, solicitud, comparación y bandejas desde el servidor.
- El comprador abre la galería completa tocando la miniatura, tanto en comparación como en chat. La tienda mantiene la portada del cliente como acceso a sus fotos y ve por separado las fotos de su propia oferta. Se conserva la preferencia del usuario de no duplicar el acceso a las fotos de la solicitud con un botón.
- Se leen `requestChangedSinceQuote`, `quotedRequestVersion` y `quotedRequest`; se informa una sola vez al entrar al chat de que la solicitud cambió, sin avisos persistentes dentro de los cards y sin bloquear la compra. El detalle de tienda compara descripción y fotos de lo cotizado con la solicitud actual, sin controles de edición ni copia histórica inventada cuando el servidor no la entrega.
- `offer.request_changed` abre el chat si trae `conversationId`, o el detalle de venta por `searchRequestId`. `offer.updated` conserva los campos modificados y el identificador de la oferta: al abrir la notificación se invalidan las consultas pertinentes y se muestran precio/fotos/marca/delivery/nota actualizados. Ese contexto solo acompaña a la oferta indicada, no a otra tienda elegida en la comparación. La compra espera una lectura actualizada exitosa; si falla, se ofrece reintentar la lectura.
- Los avisos refrescan bandejas, detalle y conversación vía revisiones compartidas, con la app abierta y al tocar un push. Un push en primer plano también refresca si el socket está desconectado, sin duplicar el banner interno cuando el socket está conectado.

La discrepancia de `ACCEPTED` se resolvió en la app respetando el permiso explícito `actions.canEditQuote`: no se habilita edición contra un `false` del backend, aunque el repositorio admita ese estado. Se impide además editar estados terminales aun si hubiese datos anteriores en caché. Las respuestas antiguas conservan su portada singular; un plural explícitamente vacío se respeta.

Se añadieron pruebas de transporte y compatibilidad, ediciones con campos omitidos, borrado completo, guardados sin recotización, recotización explícita, conflictos de compra, cargas pendientes/fallidas, cuota de uploads, invalidación por push/socket, selección de la oferta correcta y compra tras lectura actualizada. Se revisaron capturas con Hanken Grotesk real a 320 y 430 px y texto al doble, incluyendo el editor, galerías y comparación de snapshots. Se conserva el sistema visual vigente y su limitación de contraste del texto blanco pequeño sobre naranja ya documentada.

Validación final de esta entrega: `flutter analyze --no-pub` sin incidencias; suite completa con **921 pruebas aprobadas**; quince pruebas adicionales de revisión visual aprobadas con capturas temporales en `/tmp/guia-phase2-qa`.

Pendiente para la validación conjunta de la fase 7: API y migraciones del ambiente, cámara/galería de iOS y Android, recepción real de FCM, TalkBack/VoiceOver y recorrido completo en dispositivos. El código y las pruebas automatizadas no sustituyen esa comprobación.

## Fase 3 Perfiles tienda y taller y fronteras de sesión

Es la base para usar con seguridad la HU 007.

- [x] Leer `profiles { active, store, workshop }` desde `/users/me` y `/users/me/profiles`, manteniendo separados `userType`, perfiles disponibles y verificación del taller.
- [x] Incorporar el selector solo cuando existen tienda y taller. Mostrar de forma constante el perfil activo y el estado de carga o error durante el cambio.
- [x] Implementar `POST /users/me/profiles/switch`: guardar únicamente el nuevo access token y luego recargar `/users/me`. Conservar refresh token y sesión de otros dispositivos; no implementar el comportamiento inicial del commit anterior al fix de QA.
- [x] Coordinar switch, refresh HTTP y recuperación del socket para que una respuesta anterior no sobrescriba el token nuevo. El rol usado para renderizar acciones debe concordar con el token y la respuesta actual del servidor.
- [x] Bloquear envíos mientras se cambia de perfil; invalidar solicitudes, compras, ventas, métricas y datos privados dependientes del perfil. Salir de rutas y conversaciones que no corresponden al nuevo contexto y manejar borradores pendientes de forma explícita.
- [x] Mantener identidad, datos compartidos, notificaciones y push ligados a la cuenta. Actualizar la autenticación del socket cuando corresponda y sus suscripciones a conversaciones; no crear cuentas o salas de usuario separadas por perfil.
- [x] Recargar los chats: la tienda ve operaciones donde vende, el taller donde compra y ambos ven los chats directos.
- [x] Ampliar el ruteo de avisos de la fase 2 para cuentas duales. Si el aviso corresponde al otro perfil, ofrecer abrirlo en ese perfil y completar el cambio antes de acceder a la operación.

Criterios de cierre: ningún dato privado queda visible por conservar el mismo `userId`; funcionan cambios consecutivos, errores de red, respuestas tardías, refresh concurrente y avisos destinados al otro perfil. Se prueba también el comportamiento entre dos dispositivos, porque el perfil activo es un dato de la cuenta y no una preferencia local del teléfono.

Implementación: selector manual desde Perfil e indicador informativo discreto en Home; cambio access-only serializado con refresh; sincronización del perfil activo al retomar la app; bloqueo de transportes y descarte de respuestas antiguas; ámbito privado de providers y router nuevos por cambio; avisos con confirmación antes de abrir otro perfil. La cuenta y las notificaciones permanecen compartidas. Verificación: 955 pruebas aprobadas, analizador sin incidencias; recuperación final comprobada con 26 pruebas de perfiles/credenciales/socket. Validación manual conjunta: [pruebas-fases-2-y-3.md](pruebas-fases-2-y-3.md). Las comprobaciones con backend desplegado y dispositivos reales quedan pendientes de esa ejecución manual.

## Fase 4 Apertura del segundo perfil y reseñas separadas

Depende del cambio de perfil seguro de la fase 3.

- [x] En Perfil, ofrecer abrir taller desde tienda o abrir tienda desde taller. No ofrecerlo a consumidor ni mecánico individual.
- [x] Para taller, pedir solo descripción de hasta 2000 caracteres y hasta cincuenta especialidades únicas. Para tienda, dirección de hasta 500 caracteres, cobertura y delivery. Reutilizar los selectores existentes.
- [x] No volver a pedir nombre, foto, teléfono, ubicación ni RIF. Explicar qué datos se comparten y qué datos pertenecen a cada perfil.
- [x] Tras crear, actualizar el resumen de perfiles sin cambiar el activo automáticamente. Ofrecer después la acción explícita de entrar al perfil nuevo mediante switch.
- [x] Permitir completar este flujo mientras la cuenta espera aprobación. Revisar el overlay de cuenta no aprobada para que no impida acceder a esta parte del registro, manteniendo los bloqueos de las operaciones que sí requieren aprobación.
- [x] Mostrar el taller nuevo como pendiente de verificación. No confundir `workshop.verified: false` con el estado de aprobación de toda la cuenta ni prometer aparición inmediata en el directorio.
- [x] Añadir el perfil objetivo a los contratos de feedback, rutas, repositorios y claves de providers de reseñas. Enviar `STORE` para tienda y `MECHANIC` para taller o mecánico en los dos endpoints de lectura indicados por el backend; no enviar `WORKSHOP` como filtro de reseñas.
- [x] Conservar validaciones de tienda propia y autorreseña del servidor. En acciones de desactivación existentes, explicar el alcance sobre ambos perfiles sin inventar desactivación independiente ni nuevas restricciones por operaciones pendientes.

Criterios de cierre: creación sin duplicar cuenta o RIF, perfil activo intacto después del alta y reseñas de tienda y taller separadas aunque compartan el mismo usuario.


Fase 4 implementada en el front: alta del segundo perfil sin cambiar el activo, reseñas recibidas y valoración propia filtradas por perfil, rutas y cachés separadas por usuario y perfil, y aviso del alcance de eliminar una cuenta dual. La creación de reseñas conserva el contrato del servidor y sus validaciones. Validación automatizada conjunta: 1048 pruebas aprobadas; continúa pendiente el recorrido manual con API desplegada y dos dispositivos.

## Fase 5 Vendedores internos de la tienda

La interfaz solo se habilita con perfil STORE activo y acceso autorizado a la tienda.

- [x] Agregar gestión desde Perfil: listar activos, crear, renombrar y eliminar con confirmación. Validar nombres recortados de 1 a 60 caracteres y presentar los conflictos de nombre y el límite de cincuenta activos.
- [x] Guardar localmente el vendedor de este teléfono, con claves aisladas por cuenta y tienda. Permitir “Sin vendedor”, impedir su uso en perfil taller y limpiar la asociación al cerrar sesión o ante `SELLER_NOT_AVAILABLE`.
- [x] Añadir `sellerId` al POST de creación de oferta cuando exista una asociación. En el flujo actual, el POST puede ocurrir al abrir la consulta INQUIRY, antes de escribir un precio: cubrir ese punto, no solo el formulario de cotización.
- [x] Si el vendedor dejó de estar disponible, informar, borrar la asociación y dejar seleccionar otro o continuar sin vendedor. No reenviar la operación automáticamente con una asignación diferente.
- [x] Mostrar el vendedor de la operación en ventas y `myOffer`, incluyendo la marca de eliminado. Cambiar la preferencia del teléfono no reasigna ofertas anteriores.
- [x] Incorporar el selector manual mediante `PATCH /offers/:id/seller`, usando `actions.canChangeSeller`. Para quitar la asignación enviar la clave obligatoria `sellerId: null`.
- [x] Manejar `SELLER_LOCKED` cuando la compra gane la carrera. No permitir reasignar compras, entregas o cancelaciones posteriores a la compra. Un vendedor eliminado se conserva en su venta, pero no se ofrece para asignaciones nuevas.
- [x] No mostrar vendedor al comprador ni convertir estos nombres internos en cuentas, logins o permisos nuevos.

Criterios de cierre: las ventas nuevas usan la asociación elegida, las anteriores mantienen la suya y la asignación queda bloqueada definitivamente al comprar.

Implementación: gestión y preferencia local desde Perfil → Vendedores; asignación manual desde el chat de tienda → Ver detalle → Vendedor interno. La preferencia se incorpora al POST que abre la consulta, no al PATCH de cotización. No hay reintento automático al cambiar o retirar la selección. Pruebas manuales: [pruebas-fase-5.md](pruebas-fase-5.md). La validación conjunta en dispositivos y la métrica M-T14 pertenecen a las fases 7 y 6, respectivamente.

Validación: suite completa de 1104 pruebas aprobada y 63 pruebas dirigidas tras los ajustes finales. Análisis estático y revisión de límites de arquitectura sin incidencias; capturas revisadas con fuente real y texto aumentado.

## Fase 6 Dashboard móvil

Prerequisito transversal completado: corrección de la auditoría global de
arquitectura. El inventario reproducible quedó sin hallazgos, con pruebas de
fronteras sin excepciones, 1110 pruebas de regresión aprobadas y análisis limpio.
El alcance de esta fase es únicamente la app, según la aclaración del usuario.

### Dashboard móvil

- [x] Integrar explícitamente M-T14 en `StoreDashboardView` con filas adaptables a teléfonos pequeños y texto ampliado.
- [x] Leer vendedor, ventas, total y porcentaje; respetar el período del dashboard y la unidad `currency_usd`, visible como USD. Unidad corregida a USD por confirmación del usuario; se conservan los importes, sin conversión cambiaria.
- [x] Mostrar activos con cero ventas, eliminados con ventas en el rango y la fila sin asignación como «Tienda». El dashboard muestra hasta tres filas y abre el resto en un modal con buscador. El listado completo respeta orden y porcentajes entregados por el backend; un período sin ventas muestra ceros.
- [x] Invalidar el dashboard después de gestionar o reasignar vendedores y ante eventos relevantes de ventas o reconexión. Mantener estados de carga, error, vacío y restricciones del dashboard existente.

### Panel web: fuera del alcance solicitado

- [ ] En el detalle administrativo de venta, incorporar vendedor, galerías, marca de solicitud modificada, versión y snapshot de lo cotizado frente a la solicitud actual.
- [ ] Verificar los mensajes de sistema de actualización en el chat de monitoreo, como contenido de solo lectura.
- [ ] Verificar M-T14 tanto en el dashboard de tienda como en el que consulta el administrador. El resumen indica que el renderizador `status_table` ya existe, pero no se verificó su código.
- [ ] Añadir ruteo de `provider.profile_added` a verificación del taller, reseñas e histogramas por perfil y presentación de datos compartidos de la cuenta.
- [ ] Revisar los límites nuevos de filtros, fechas y paginación del monitoreo; tratar el 400 de búsquedas que abarcan más de quinientas tiendas o compradores como una petición de afinar el filtro.

Cierre de desarrollo móvil: M-T14 se integra mediante el flujo existente de reports, con entidad tipada y validación en data; las capas de presentación no interpretan JSON ni acceden a repositorios. Las pruebas cubren el contrato, fechas, permisos, recarga y presentación. La conciliación de ventas reales en el ambiente de prueba queda en fase 7, con pasos en `pruebas-fase-5.md`. Las tareas del panel anteriores se conservan como referencia fuera del alcance; no bloquean esta fase ni se implementaron.

## Fase 7 Validación conjunta y cierre de la entrega

- [x] Contratos y regresión sobre la implementación real, incluyendo respuestas antiguas sin campos nuevos.
- [x] Integración Flutter–API local: editar después de cotizar, comparar versiones, recotizar, comprar y bloquear ediciones posteriores. Carreras entre edición, precio y compra cubiertas también contra PostgreSQL.
- [x] Fotos, contratos y borradores: cero, cinco, sexta rechazada, tipo/tamaño inválidos, 429, URL ajena/asociada, retiro/restauración y límite histórico. Una carga fallida no permite publicar un conjunto parcial.
- [x] Perfiles con uno o ambos, aprobación pendiente, taller sin verificar, switch/refresh simultáneos, notificaciones de otro perfil y logout. Aislamiento entre dos contextos de sesión automatizado; dos teléfonos físicos quedan abajo.
- [x] Vendedores: duplicados, cincuenta activos, eliminación desde otro contexto, asociación inválida, reasignación frente a compra y ausencia de datos privados en el API del consumidor.
- [x] Métricas: conciliación local con entregadas, envío excluido, sin vendedor y ceros. Límite mensual de Caracas y clave del Home comprobados en el backend; el cliente no calcula el bono.
- [x] QA automatizado de carga/error/vacío/datos, texto ampliado, áreas seguras, movimiento reducido y anchos 320/375/430 dp. Casos adicionales en horizontal, contraste y objetivos de 48 dp; se documenta la excepción de contraste del sistema visual existente.
- [x] Compilar iOS Simulator y Android ARM64; comprobar arranque en simulador; registrar versiones, referencias, huellas del código y 49 migraciones del entorno local aislado.
- [ ] Aceptación en iOS y Android físicos: cámara, galería, permisos, notificaciones APNs/FCM, dos teléfonos, VoiceOver y TalkBack.
- [ ] Conciliar con ventas conocidas y registrar versiones/migraciones del ambiente remoto de aceptación.

Validación automatizada completada: 1141 pruebas móviles, tres recorridos reales Flutter–API y 2400 pruebas del backend aprobados; análisis y auditoría sin hallazgos. Informe, ejecutor reproducible y lista física pendiente: [pruebas-fase-7.md](pruebas-fase-7.md). El cierre para publicación depende de las dos casillas de aceptación anteriores.

El diseño seguirá `DESIGN_SYSTEM.md` vigente: Hanken Grotesk, Lucide y las reglas actuales de color de botones. Este plan no modifica el sistema visual ni da por aprobadas excepciones nuevas.

## Puntos de contrato que requieren atención al implementar

1. El resumen habla de restaurar fotos históricas, pero los endpoints de detalle revisados exponen fotos activas. Se puede implementar deshacer y restaurar URLs conocidas durante el borrador; una biblioteca completa de las veinte fotos entre sesiones necesitaría un contrato adicional. No se prometerá esa biblioteca sin disponer de los datos.
2. `ProfilesController` conserva una descripción de Swagger que habla de reemplazar “tokens”. El servicio y el fix de QA devuelven solo `accessToken`; prevalece ese contrato y no se rota el refresh token al cambiar de perfil.
3. El repositorio de ofertas permite actualizar INQUIRY, SENT y ACCEPTED, mientras `actions.canEditQuote` del detalle de tienda solo declara INQUIRY o SENT. Probar y alinear esa diferencia antes de habilitar una acción de edición en ACCEPTED.
4. Cambiar precio explícitamente, incluso enviando el mismo valor, renueva el snapshot en el código revisado; una edición de fotos o marca no debe reenviar precio por comodidad del formulario.
5. La inclusión del mes de Caracas en la clave del Home resuelve el cruce de período en el servidor; no implica que cada compra entregada invalide inmediatamente su caché. La app conserva el orden recibido.

## Orden de ejecución propuesto

Fase 0 → fase 1 → fase 2 → fase 3 → fase 4 → fase 5 → fase 6, con pruebas y criterios de cierre en cada entrega. La fase 7 concentra la validación cruzada del conjunto. El panel queda fuera del alcance por indicación del usuario.

Las fases 1 a 6 están implementadas y la validación automatizada de la fase 7 está completada. Queda la aceptación de fase 7 en teléfonos físicos y en el ambiente remoto. La revisión de límites y deuda arquitectónica de estos flujos está en `revision-arquitectura-perfiles.md`.

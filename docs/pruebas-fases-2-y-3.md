# Pruebas conjuntas de las fases 2, 3 y 4

Entrega: fotos y edición de ofertas (fase 2), cambio entre perfiles de tienda y taller (fase 3) y alta del segundo perfil con reseñas separadas (fase 4).

## Preparación

- Instalar esta versión de la app y usar el backend actualizado con sus migraciones.
- Tener una cuenta con tienda y taller, una cuenta compradora distinta y una tienda distinta para cotizarle al taller. Ahora puedes añadir el perfil que falta desde **Perfil → Crear taller / Crear tienda**. Una cuenta con un solo perfil todavía no muestra el selector para cambiar.
- Tener una solicitud abierta con cinco fotos, otra sin fotos, una consulta sin cotizar y una oferta enviada que aún no se haya comprado ni expirado.
- Para las pruebas entre dispositivos, abrir la misma cuenta dual en dos teléfonos. Para las notificaciones, permitir push y probar con la app abierta, en segundo plano y cerrada.
- Usar al menos un iPhone y un Android, una pantalla pequeña y otra grande, y repetir las pantallas nuevas con tamaño de texto aumentado.

## Fase 2: fotos, edición y solicitud cotizada

En la tienda: **Solicitudes → consulta del cliente → Cotizar**. Después de enviar una oferta editable: **Editar oferta** en la esquina superior derecha del chat, junto al nombre y sin icono.

- [ ] **Fotos de la solicitud:** iniciar o continuar el chat de una solicitud con cinco fotos. La miniatura muestra la foto principal; tocarla permite recorrer las cinco, volver al chat y abrirlas otra vez. No aparece el botón redundante «Ver fotos de la solicitud».
- [ ] **Encabezado:** «Editar oferta» aparece solo para la tienda cuando la oferta sigue siendo editable. No aparece un botón grande dentro del card. Repetir con texto al 200 % y confirmar que se puede tocar en una pantalla pequeña.
- [ ] **Teclado:** entrar al chat sin tocar el mensaje. El input queda abajo y el teclado cerrado. Abrir/cerrar el teclado y regresar desde la galería conserva la posición correcta del input.
- [ ] **Detalle en modal de tienda:** entrar al chat con una oferta. El resumen mantiene miniatura, repuesto, vehículo y total. «Ver detalle» abre una hoja con desglose de importes, fotos de la oferta, solicitud del cliente y nota de tienda; abrirla no cambia la altura de la tarjeta ni desplaza el chat. Una foto permite recorrer todas a pantalla completa. Cerrar las fotos regresa al detalle y cerrar el detalle regresa al chat.
- [ ] **Fotos de la oferta:** cotizar con cero, una y cinco fotos. Probar cámara y galería, quitar una foto antes de guardar e intentar añadir una sexta. El máximo es cinco y no se publica una selección incompleta.
- [ ] **Comprador:** ver las fotos de la oferta en la comparación y en el chat. Tocar la miniatura abre la galería de esa oferta y permite recorrer todas sus fotos.
- [ ] **Reabrir:** salir del chat y volver desde ambas cuentas. Las fotos y su orden siguen correctos; se distinguen las fotos de la solicitud de las fotos de la oferta de la tienda.
- [ ] **Editar oferta:** comprobar que el enlace del encabezado abre con precio unitario, delivery, marca, nota y fotos actuales. Cambiar campos, guardar y comprobar el resultado desde la cuenta compradora. Cancelar no modifica la oferta publicada.
- [ ] **Solo fotos/marca/nota:** cambiar esos campos sin tocar el precio. No debe confirmarse automáticamente un precio para una solicitud que cambió después de cotizar.
- [ ] **Quitar y restaurar:** quitar una foto existente y restaurarla antes de guardar. Recupera la misma posición, incluida la portada, y no obliga a subirla de nuevo.
- [ ] **Solicitud modificada:** después de recibir una cotización, el comprador cambia descripción o fotos. Al entrar al chat de tienda aparece una sola vez el diálogo «Solicitud modificada», con el aviso de que el cliente modificó la solicitud del repuesto y debe revisarse si corresponde actualizar la cotización. Se cierra con «Entendido». Los cards no muestran avisos de cambio. La tienda puede comparar la versión cotizada con la actual desde los detalles de la solicitud.
- [ ] **Confirmar precio:** con una solicitud modificada, abrir Editar oferta sin modificar los campos. Si la solicitud cambió, el botón muestra «Confirmar precio» y permite confirmar el mismo importe sin checkbox. Cambiar el importe y guardar también confirma el precio. Editar únicamente fotos, marca o nota muestra «Guardar cambios» y conserva la cotización anterior; al volver a entrar al chat puede aparecer de nuevo el aviso.
- [ ] **Notificación de solicitud modificada:** abrirla como tienda. Llega a la solicitud/chat correcto y carga la versión actual.
- [ ] **Notificación de oferta actualizada:** abrirla como comprador. Llega a la oferta correcta, avisa qué se modificó y recarga los datos antes de permitir comprar.
- [ ] **Precio cambiado al comprar:** abrir una oferta, cambiar el precio desde la tienda y comprar desde la pantalla que aún mostraba el anterior. La app exige revisar el total nuevo; no compra silenciosamente con un importe distinto.
- [ ] **Edición tras comprar:** comprar desde el chat y volver inmediatamente a la solicitud. «Editar solicitud» debe estar deshabilitado sin depender de que llegue el socket; también durante una recarga o un error con datos anteriores. Si el editor estaba abierto cuando se confirmó la compra desde otra sesión, ya no debe permitir guardar.
- [ ] **Cancelación y edición:** tras cancelar, recargar el estado. La app solo permite editar si el API devuelve la solicitud abierta y no hay una compra activa o entregada. El backend actual conserva la solicitud cerrada al cancelar; la decisión de reabrirla o crear otra con los datos anteriores está pendiente de definición.
- [ ] **Acciones secundarias del chat:** con una compra confirmada, abrir **⋯** en la esquina superior derecha. El cliente ve «Cancelar compra» y la tienda «No lo entregaré»; ambas abren su confirmación habitual. Cerrar la confirmación no modifica la compra. Las acciones ya no ocupan una fila en la ficha y «Marcar como Entregado» sigue visible para la tienda. El menú desaparece al entregar/cancelar y durante carga o error; queda bloqueado mientras se procesa una entrega o cancelación.
- [ ] **Oferta cerrada:** intentar editar cuando otro dispositivo acaba de comprarla, cancelarla o cuando expira. La app presenta el bloqueo del servidor y actualiza los datos.
- [ ] **Errores y validaciones:** probar foto de más de 5 MB, archivo que no sea JPEG/PNG/WebP, desconexión al subir y al guardar, nota demasiado larga y, con datos controlados, límite de subida de 60 fotos/hora. Debe explicar el error, conservar el borrador y las subidas que ya funcionaron, y permitir reintentar sin publicar solo parte de las fotos. Una nota existente no se puede vaciar porque el backend lo rechaza.

Validación del bloqueo de edición (14/11/2026): 1162 pruebas de regresión aprobadas, más cinco pruebas dirigidas del controlador y del acceso a edición. Análisis estático y auditoría sin incidencias. La compra se coordina fuera del widget para mantener el bloqueo y refrescar al volver atrás; las respuestas de un perfil descartado no refrescan el siguiente. La reactivación tras cancelar depende de que el API reabra la solicitud; el flujo del backend queda pendiente de la elección del usuario.

## Fase 3: tienda y taller en una misma cuenta

Entrada manual: **Perfil → Cambiar perfil**. Solo aparece para cuentas que ya tienen los dos perfiles. Home muestra únicamente el etiqueta informativa **Perfil · Tienda/Taller** encima del saludo; no permite cambiarlo ni agrega una barra global.

- [ ] **Visibilidad:** con cuenta dual aparece el selector en Perfil; Tienda y Taller se presentan lado a lado, sobre blanco, con pictogramas de 32 dp junto al nombre y contorno azul para el activo. La verificación queda dentro de Taller; no hay fondo naranja ni un texto de verificación suelto debajo. Con texto ampliado las opciones crecen para conservar los nombres y estados. Con solo tienda, solo taller, consumidor o mecánico individual no aparece el cambio entre tienda y taller.
- [ ] **Perfiles y verificación:** el selector lista Tienda y Taller, identifica el activo y muestra si el taller está verificado. Un taller sin verificar no se presenta como una cuenta entera rechazada.
- [ ] **Carga/error/vacío:** al cargar el selector se ve progreso. Sin red muestra error y Reintentar; si el servidor ya no devuelve ambos perfiles, informa que no están disponibles los dos y no ofrece crear uno.
- [ ] **Cambiar de tienda a taller:** confirmar la advertencia de que se descartarán borradores. Regresa al Inicio de taller, cambia el indicador y carga sus compras/solicitudes y sus acciones. No quedan visibles ventas ni formularios de la tienda.
- [ ] **Cambiar de taller a tienda:** regresa al Inicio de tienda con sus ventas y solicitudes recibidas. Repetir Tienda → Taller → Tienda varias veces y verificar también listas vacías.
- [ ] **Atrás y borradores:** dejar texto sin enviar en un chat o cambios en un formulario y abrir el selector. Cancelar conserva el borrador. Confirmar vuelve al Inicio y descarta lo no enviado; Atrás no permite volver al chat/formulario del perfil anterior.
- [ ] **Envíos en curso:** mientras se envía un mensaje, se publica una oferta o se sube una foto, intentar cambiar. La app pide esperar a que termine el envío, sin cambiar el perfil ni perder el borrador.
- [ ] **Sin red durante el cambio:** cortar internet al confirmar. Si no puede determinar qué perfil quedó activo, oculta las pantallas privadas y muestra recuperación. Restablecer internet y tocar Reintentar: abre el perfil que confirme el servidor, sin mezclar datos anteriores. También se puede cerrar sesión desde ese estado.
- [ ] **Respuestas lentas:** con red lenta, abrir una lista o chat y cambiar de perfil antes de que termine de cargar. Cuando llegue la respuesta anterior, no debe aparecer ni alterar los datos del perfil nuevo.
- [ ] **Sesión e identidad:** cambiar conserva nombre, correo, avatar, teléfono y la misma cuenta. No solicita login ni vuelve a registrar el dispositivo para push por el mero cambio de perfil. Cerrar y abrir la app conserva el perfil que tenga activo el servidor.
- [ ] **Chats por perfil:** tienda muestra conversaciones de operaciones donde vende; taller, donde compra. Los chats directos siguen accesibles en ambos. Enviar y recibir mensajes después de cada cambio, sin duplicados ni mensajes tardíos en pantallas de otro perfil.
- [ ] **Notificación del otro perfil:** desde Tienda, abrir una oferta recibida por el Taller; desde Taller, abrir un aviso de solicitud modificada de la Tienda. Pide «Cambiar y abrir», explica el descarte de borradores, cambia y abre la operación correcta. Atrás vuelve al Inicio del perfil nuevo.
- [ ] **Cancelar aviso:** cancelar «Cambiar y abrir» mantiene el perfil y la pantalla actual. La notificación no se marca leída por cancelar.
- [ ] **Avisos de chat:** abrir un mensaje de una conversación de oferta del otro perfil; debe consultar a qué lado pertenece y pedir cambiar. Un chat directo abre sin pedir un cambio innecesario.
- [ ] **Notificaciones compartidas:** cambiar de perfil no borra notificaciones ni el contador de la cuenta. Leer una notificación actualiza ese contador; un fallo al marcar como leída no elimina el aviso del servidor.
- [ ] **Dos teléfonos:** cambiar el perfil en A y volver a primer plano en B. B sincroniza el perfil activo del servidor, vuelve al Inicio si cambió y mantiene la misma cuenta. El cambio de perfil no revoca por sí mismo el refresh token del otro teléfono. El backend no emite un evento de cambio de perfil: la reconciliación se hace al retomar la app o recuperar/renovar la conexión.
- [ ] **Token vencido/socket:** con una sesión de prueba cuyo access token venza, usar una operación HTTP y recuperar el chat mientras se cambia de perfil. Debe terminar con un perfil coherente y mensajes funcionando, sin un cierre de sesión causado por dos renovaciones simultáneas.
- [ ] **Cerrar sesión y otra cuenta:** tras varios cambios, cerrar sesión y entrar con una cuenta diferente. No deben aparecer filtros, chats, solicitudes, compras, ventas ni borradores de la cuenta anterior.
- [ ] **Accesibilidad y teléfonos:** probar texto al 200 %, VoiceOver/TalkBack, botones, desplazamiento de los diálogos, teclado, notch y barra inferior. El indicador y los controles deben seguir visibles, legibles y utilizables en teléfono pequeño y grande.

## Alta del segundo perfil (parte implementada de la fase 4)

- [ ] Desde una tienda con un solo perfil: **Perfil → Crear taller**. Descripción y especialidades son opcionales; máximo 2000 caracteres y 50 especialidades distintas. No se vuelven a pedir correo, contraseña, nombre, foto, teléfono, ubicación ni RIF.
- [ ] Desde un taller con un solo perfil: **Perfil → Crear tienda**. Completar dirección, delivery, subcategorías, marcas y tipos de repuesto. No debe poder enviarse sin dirección/cobertura válida.
- [ ] Al crear, comprobar que se conserva el mismo usuario y el perfil activo. **Seguir como tienda/taller** vuelve al Perfil sin cambiarlo; **Cambiar a taller/tienda** ejecuta el cambio explícito.
- [ ] El taller nuevo queda pendiente de verificación para aparecer en el directorio. Esto no equivale a que toda la cuenta esté rechazada.
- [ ] Interrumpir la conexión al crear. El formulario conserva los datos; al reintentar consulta primero si el perfil ya existe y evita crear duplicados si la petición anterior sí llegó al servidor.
- [ ] Durante el envío se bloquean el cierre, los campos y el botón para evitar publicaciones duplicadas.
- [ ] Si la cuenta espera aprobación, usar **Completar perfiles**. Se puede añadir el segundo perfil sin habilitar las operaciones que requieren aprobación.
- [ ] Consumidores y mecánicos individuales no ven estas opciones; una cuenta con ambos perfiles muestra **Cambiar perfil**.
- [ ] Repetir con teléfono pequeño/grande, texto al 200 % y teclado abierto. Revisar errores de catálogos, carga y catálogo vacío.

## Recorrido recomendado para probarlas juntas

1. Desde el Taller de la cuenta dual, crear una solicitud con cinco fotos; recibir una oferta con cinco fotos de una tienda distinta.
2. Editar la solicitud desde Taller y confirmar que la tienda recibe el aviso. Revisar la comparación entre versiones.
3. Editar la oferta desde la tienda: primero solo fotos/nota; después confirmar explícitamente el mismo precio para la solicitud actual.
4. Cambiar la cuenta dual a Tienda y abrir desde ahí el aviso de la oferta actualizada de su Taller. Aceptar «Cambiar y abrir», revisar las fotos y el precio actual, y comprar.
5. Volver a Tienda y continuar una venta propia con otro cliente. Verificar que no aparecen los datos de la compra del Taller en esa venta y que los chats directos siguen accesibles.
6. Repetir con un cambio de perfil sin conexión, otro teléfono conectado y texto aumentado.

## Verificación realizada en desarrollo

Suite completa al cierre de la fase 4: **1048 pruebas automatizadas aprobadas**. Incluye límites de arquitectura del flujo nuevo, casos de uso, creación sin cambio automático de perfil, recuperación de reintentos, protección ante respuestas tardías, navegación entre perfiles y carga de fotos a través de las capas correspondientes. Los formularios y el selector mantienen pruebas de estados, texto al 200 % y anchos de 320/430 dp con áreas seguras. El encabezado cerrado de tienda se verifica por debajo de 140 dp a 430 dp con texto normal. `flutter analyze --no-pub` y `git diff --check` pasan. Además, se revisaron capturas con la fuente real a 320/430 dp y texto al 200 % del selector horizontal, el indicador de Home, la confirmación inferior y el modal de detalle. Estas comprobaciones no sustituyen las pruebas manuales en dispositivos ni certifican toda la arquitectura heredada; consulta `revision-arquitectura-perfiles.md`.

Revisión visual del selector y Home: 43 pruebas dirigidas de estados, arquitectura e interacción aprobadas; 33 pruebas con fuente real y recursos decodificados también aprobadas. Se inspeccionaron capturas con nombre de negocio largo, campana y vehículo en 320/430 dp, texto normal y al 200 %. El selector usa dos SVG sólidos con la atribución original de Font Awesome Free; los controles de interfaz conservan Lucide.

## Fase 4: reseñas separadas de tienda y taller

- [ ] **Etiqueta de Home:** comprobar el azul con letras blancas, el perfil correcto y que tocarla no abre el selector.
- [ ] **Reseñas recibidas:** con una cuenta dual, entrar a Perfil → Reseñas de clientes desde Tienda. Cambiar a Taller y repetir. Deben aparecer valoraciones independientes, aunque sea el mismo usuario; el encabezado indica el perfil consultado.
- [ ] **Consulta pública:** desde otra cuenta, abrir la ficha de la tienda y la del taller de ese mismo negocio. «Ver reseñas de clientes» conserva el perfil de la ficha, independientemente del perfil activo del visitante.
- [ ] **Mi valoración:** valorar una compra a la tienda desde otra cuenta y comprobar que no aparece como una valoración ya publicada del taller. Registrar un contacto válido con el taller y comprobar que permite su propia valoración según las reglas del backend.
- [ ] **Acceso desde la ficha:** como consumidor, abrir Buscar taller/mecánico → ficha → «Dejar valoración». Debe verse incluso sin historial local de contactos. El formulario indica que se valora el servicio mecánico; una reseña desde Compras indica que se valora la tienda.
- [ ] **Contacto obligatorio:** con una cuenta sin contacto previo, intentar publicar y comprobar el aviso que dirige a Llamar o WhatsApp. Contactar mediante una de esas acciones de la ficha y volver a publicar. Repetir en otro teléfono: el acceso no depende de lo guardado en el dispositivo. El recordatorio de reseñas pendientes se programa a las 24 horas; no es una espera obligatoria para valorar desde la ficha.
- [ ] **Edición:** editar una valoración existente. Confirmar que cambia en el perfil objetivo y conserva su compra cuando corresponde; no sustituye la valoración del otro perfil.
- [ ] **Paginación y actualización:** usar un negocio con varias páginas de reseñas. Cargar más, volver, refrescar y cambiar de perfil. No deben mezclarse listas, puntuaciones ni respuestas tardías.
- [ ] **Red y estados:** revisar carga, error y reintento, lista vacía y datos. Repetir con texto ampliado y pantallas pequeñas.
- [ ] **Validaciones del servidor:** comprobar con cuentas QA que se mantienen los rechazos de autorreseña y compra a tienda propia. No debe mostrarse un éxito cuando el servidor rechaza la operación.
- [ ] **Cuenta compartida:** abrir la confirmación de eliminar una cuenta dual y cancelar. Debe explicar que afecta a tienda y taller y conservar las confirmaciones existentes; no ofrece eliminar un solo perfil.
- [ ] **Dos dispositivos:** repetir el cambio de perfil y volver a abrir reseñas recibidas en el otro dispositivo después de sincronizar la sesión.

Contrato verificado contra el backend local: ambas lecturas usan `profile=STORE` para tienda y `profile=MECHANIC` para taller/mecánico. Nunca se envía `WORKSHOP` como filtro. El POST conserva `offerId` o `targetId` sin añadir un perfil que el servidor no solicite. Las pruebas de transporte, claves de caché, paginación y respuestas tardías están en `test/features/reviews/phase4_review_profiles_test.dart`.

Corrección del acceso a valoraciones de servicio: **93 pruebas dirigidas aprobadas** (reseñas, ficha pública y arquitectura), análisis estático sin incidencias y capturas revisadas a 320/430 dp con texto al 200 %. Se verifica que el historial local no oculta el acceso, que el servidor sigue rechazando publicaciones sin contacto y que los botones crecen sin recortar sus textos. No se creó ninguna reseña real durante esta comprobación.

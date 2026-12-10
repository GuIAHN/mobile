# Solicitudes compartidas en GuIA móvil

El cliente toca el enlace que le envió su mecánico, revisa las cotizaciones y, otro día, vuelve a encontrarlas en **Solicitudes → Compartidas**. La primera apertura con sesión guarda la solicitud en su cuenta. También podrá consultarla desde otro teléfono.

La base es la ficha de solo lectura que ya abre enlaces en Android e iOS en `mobile/testing`. El diseño añade el regreso desde el login y un historial dentro de la app. [Ficha existente en testing](https://github.com/GuIAHN/mobile/blob/ca611b441d1e294578ee0cace0d381f37f4df025/lib/features/shared_request/presentation/shared_request_page.dart)

## Primera apertura desde un mensaje

1. **Con sesión activa**, GuIA valida el enlace, registra la apertura y muestra la ficha. La primera vez aparece el aviso «Guardada en Solicitudes → Compartidas». El cliente ya puede leer mientras se muestra el aviso.
2. **Si hace falta iniciar sesión**, se abre el login habitual con el mensaje «Inicia sesión para ver esta solicitud y guardarla en tu cuenta». Al terminar el ingreso o el registro, se abre directamente el repuesto que motivó la visita. Si cancela, se descarta el enlace pendiente.
3. **Al abrir de nuevo el enlace**, GuIA trae las cotizaciones actuales y mueve la solicitud al principio de su historial. Cada solicitud ocupa una sola fila.

## Volver desde Solicitudes

La cabecera de **Solicitudes** tendrá una fila compacta **Compartidas**, con el icono de enlace a la izquierda y una flecha a la derecha. Estará encima del buscador para que se pueda abrir incluso cuando la bandeja del perfil esté vacía. Al tocarla se abre el historial. El buscador y los filtros siguen operando sobre la bandeja del perfil.

Bocetos con datos de ejemplo. A la izquierda está el historial. A la derecha, la ficha al tocar la primera fila.

```text
‹          Compartidas                 ‹      Solicitud compartida     ↻

  Pastillas de freno           ›          Abierta             Solo lectura
  Toyota Corolla 2018                     Pastillas de freno
  Abierta                                 Toyota Corolla 2018
                                          Categoría          Cantidad
  Filtro de aceite             ›          Frenos             2 unidades
  Chevrolet Aveo 2012
  Cerrada                                 Cotizaciones  1

                                          Tienda RP-123456
                                          Repuestos                $38.00
                                          2 unidades · $19.00 c/u
                                          Envío                     $3.00
                                          Total                $41.00 USD
```

El repuesto y el vehículo permiten reconocer cada solicitud de un vistazo. La tarjeta completa abre la ficha. El detalle reutiliza la galería, los alias de tienda, el desglose de precios y la paginación de `testing`. En una cotización vencida o modificada se conserva el aviso que explica su vigencia. Al volver desde una ficha abierta en el historial, el cliente regresa a la misma posición de la lista.

## Apariencia y estados

Usar Hanken Grotesk, fondo gris claro de GuIA y tarjetas blancas con radio de 20 dp. El historial lleva 24 dp de margen lateral, tarjetas con 16 dp de espacio interior y 12 dp entre filas. La ficha distingue el resumen de las cotizaciones con una cabecera carbón. El nombre del repuesto encabeza el resumen, seguido por el vehículo y los datos de la pieza. El estado y el acceso de solo lectura quedan visibles. Cada tarjeta de tienda alinea los importes a la derecha y destaca el total en USD debajo del desglose. Con texto ampliado, los datos se distribuyen en más filas. La acción de actualizar está en la barra superior. Los iconos Lucide acompañan la navegación y el estado siempre se expresa con palabras. [Sistema de diseño móvil](../../DESIGN_SYSTEM.md)

| Momento | Qué ve el cliente |
| --- | --- |
| Primera carga | Filas de carga en el historial e indicador de progreso en la ficha. |
| Historial vacío | «Aquí aparecerán las solicitudes que abras desde un enlace». |
| Solicitud sin cotizaciones | El repuesto y sus fotos siguen visibles. Bajo «Cotizaciones» se lee «Todavía no hay cotizaciones». |
| Falla la conexión | Un mensaje junto a «Reintentar». El enlace pendiente se conserva para completar la apertura y el guardado. |
| Enlace desactivado | «Este enlace ya no está disponible. Pide un enlace nuevo a quien lo compartió». La entrada sale del historial al actualizar. |

## Qué guarda la cuenta

El backend conservará la relación entre la cuenta que abrió el enlace, la solicitud y la versión del enlace que dio acceso. La fecha de última apertura ordenará el historial. Una apertura repetida actualizará esa misma entrada. El listado y el detalle comprobarán que el acceso siga vigente y mostrarán los datos actuales del repuesto y sus cotizaciones.

El vencimiento de la solicitud permite seguir leyendo las cotizaciones como históricas. Desactivar el enlace corta el acceso también desde **Compartidas**. Si el taller comparte un enlace nuevo, cada destinatario recupera el acceso al abrirlo. El historial empieza con las aperturas identificadas y queda disponible para los perfiles móviles de esa cuenta.

## Cómo validar la experiencia

- Tocar un enlace desde WhatsApp con GuIA cerrada y abierta, en Android e iOS. Probar sesión activa, login, registro y cancelación.
- Abrir dos veces, volver por **Compartidas** y entrar desde otro teléfono. Debe aparecer una sola fila. Al cambiar a otra cuenta, debe cargarse el historial de esa cuenta.
- Desactivar y reactivar el enlace desde el perfil del emisor. Comprobar el enlace anterior, la entrada del historial y la apertura del enlace nuevo.
- Revisar un teléfono pequeño y uno grande con texto al 200 %, VoiceOver o TalkBack y movimiento reducido. La fila debe anunciar repuesto, vehículo y estado como una sola acción. Verificar contraste, áreas seguras y objetivos táctiles de al menos 48 dp en Android y 44 pt en iOS.

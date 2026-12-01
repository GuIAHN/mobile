# Pruebas de las fases 5 y 6: vendedores y dashboard

Usar una tienda aprobada y una cuenta de consumidor en otro teléfono. Los vendedores son nombres internos de la misma tienda; no tienen correo, contraseña ni permisos propios.

## Gestión desde Perfil → Vendedores

- [ ] Añadir un vendedor y seleccionar su nombre para este teléfono. Cerrar y volver a abrir la app: debe conservarse la selección.
- [ ] Renombrarlo; comprobar que las listas de operaciones actualizan su nombre al volver a abrirlas.
- [ ] Intentar un nombre vacío, uno de más de 60 caracteres y un duplicado variando mayúsculas. Debe mostrarse el error y permitir corregirlo.
- [ ] Comprobar el límite de 50 activos. Los eliminados no cuentan para ese límite.
- [ ] Eliminar y cancelar primero la confirmación: debe conservarse. Confirmar después: desaparece de las nuevas selecciones y conserva su identidad en las operaciones anteriores como «Eliminado».
- [ ] Si el eliminado era el vendedor de este teléfono, comprobar que queda «Sin vendedor».

## Operaciones nuevas y ofertas existentes

- [ ] Seleccionar Ana, abrir una solicitud nueva y pulsar Iniciar chat, sin cotizar aún. En el chat → Ver detalle debe figurar Ana como vendedor interno.
- [ ] Cotizar esa consulta. Cambiar después la preferencia del teléfono a José: la oferta anterior debe conservar a Ana; una consulta nueva debe usar a José.
- [ ] Seleccionar «Sin vendedor» y abrir otra consulta: no debe asignar un vendedor.
- [ ] En chat → Ver detalle → Vendedor interno → Cambiar vendedor, asignar otro nombre y luego «Sin vendedor». Esto solo cambia esa operación; la preferencia del teléfono se conserva.
- [ ] Comprar desde el consumidor y volver al detalle de la tienda: ya no debe permitir cambiar el vendedor. Repetir después de entregar o cancelar una compra.
- [ ] Intentar reasignar mientras el consumidor confirma la compra. Si la compra gana, debe mostrar el aviso de bloqueo y recargar la información; no debe reenviar la asignación.
- [ ] Revisar Mis ventas: muestra el vendedor de cada operación, «Sin vendedor» o «Eliminado», según corresponda.
- [ ] Como comprador, revisar comparación, chat y compras: nunca deben aparecer estos nombres internos ni controles de asignación.

## Dos teléfonos, perfiles y conexión

- [ ] Con la misma cuenta en dos teléfonos, elegir vendedores distintos. Cada teléfono debe usar su propia selección.
- [ ] Eliminar desde otro teléfono el vendedor seleccionado. Intentar abrir una consulta con él: debe avisar, limpiar la selección y dejar la decisión al usuario. Elegir otro o «Sin vendedor» y reintentar manualmente; no debe crear consultas duplicadas.
- [ ] Cambiar Tienda → Taller: no debe mostrar gestión ni aplicar el vendedor de Tienda. Volver a Tienda conserva la preferencia si sigue siendo válida.
- [ ] Cerrar sesión y volver a entrar: la selección del teléfono debe estar limpia. Entrar con otra cuenta nunca debe heredarla.
- [ ] Repetir cargas, error/reintento, lista vacía y datos con conexión interrumpida. Una operación fallida no debe anunciar éxito.
- [ ] Revisar en pantalla pequeña y grande, con texto al 200 %, teclado abierto y áreas seguras: campos, nombres largos, botones y confirmaciones deben seguir accesibles mediante desplazamiento.

Estas pruebas no requieren convertir los vendedores en usuarios nuevos.

## Fase 6: Inicio → Estadísticas → Ventas por vendedor

- [ ] Entrar con perfil Tienda y revisar el bloque «Ventas por vendedor», debajo del resumen de actividad. El resumen muestra como máximo tres filas: Tienda y dos vendedores, o tres vendedores si no hay fila de Tienda. Cada fila muestra nombre, total en USD, cantidad de ventas y porcentaje del total.
- [ ] Con quince vendedores, abrir «Ver desglose»: debe mostrar el listado completo del período con buscador. Buscar por nombre, por «Tienda» y por «eliminado»; comprobar ceros y el estado sin coincidencias. Limpiar la búsqueda debe recuperar la lista completa.
- [ ] Cambiar el período desde el selector del resumen. Todas las métricas deben usar el mismo rango; al volver al período anterior deben recuperar sus cifras correspondientes.
- [ ] Conciliar con las ventas entregadas por fecha de entrega. Una compra pendiente de entrega no debe sumarse; el total vendido excluye el costo del envío. La unidad debe ser USD en el resumen y en el desglose; los importes deben coincidir con las ventas, sin conversión cambiaria.
- [ ] Revisar un vendedor activo sin ventas, uno eliminado con ventas en el rango y una venta sin vendedor. Deben conservarse las filas y etiquetas del servidor, incluido «Tienda» para las operaciones sin vendedor asignado; el listado completo conserva el orden y los porcentajes del API.
- [ ] Seleccionar un período sin entregas: las filas existentes deben mostrar cero. Si el servidor devuelve una lista vacía, debe explicarse que no hay vendedores ni ventas para ese período.
- [ ] Renombrar o eliminar un vendedor desde Perfil → Vendedores y volver al dashboard. Debe solicitar datos actualizados. Entregar una compra y volver a revisarlo; repetir tras perder y recuperar la conexión. Comprobar la recarga manual si el evento no llega.
- [ ] Interrumpir la conexión y reintentar. Si el API no incluye M-T14 o no puede entregar un desglose válido, debe aparecer un mensaje con «Actualizar», sin inventar ceros ni mostrar una parte de los importes.
- [ ] Cambiar a Taller: no deben cargarse las métricas privadas de Tienda. Volver a Tienda y cambiar de cuenta: no deben heredarse cifras de la sesión anterior.
- [ ] Revisar carga, error, vacío y datos en pantallas de 320, 375 y 430 dp, con texto al 200 %, áreas seguras y movimiento reducido. Los nombres largos y cifras deben leerse mediante desplazamiento vertical, sin desbordamientos horizontales. Revisar también VoiceOver y TalkBack en dispositivo.

La fase 6 se limita a la app. La conciliación con ventas reales, los eventos del ambiente y las comprobaciones entre dispositivos forman parte de la fase 7.

## Verificación de desarrollo

- Ajuste del 14/11/2026: resumen limitado a tres filas, alias visual «Tienda» por identidad nula, modal de desglose y búsqueda local. Los nombres y cifras originales del API se conservan; no se recalculan porcentajes. Pasaron 53 pruebas dirigidas y, tras ajustar el espacio con teclado, los nueve casos del desglose volvieron a pasar. Auditoría: 553 archivos Dart sin hallazgos.

- Fase 6: suite completa aprobada con **1133 pruebas**; **51 pruebas dirigidas** de reports, dashboard, composición y arquitectura también pasan.
- `flutter analyze --no-pub` sin incidencias y `git diff --check` limpio.
- `python3 tool/audit_architecture.py --check`: **550 archivos Dart**, sin hallazgos en las fronteras auditadas. El dashboard conserva el flujo Widget → Provider → UseCase → Repository → DataSource; la coordinación entre módulos permanece en composición.
- M-T14: pruebas de filas activas/eliminadas/sin vendedor, ceros, orden y porcentajes del servidor, fechas, compatibilidad con respuestas antiguas, moneda no soportada y rechazo completo de datos financieros inválidos. La recarga por intención compartida y el bloqueo del dashboard de Tienda desde Taller también están cubiertos.
- Capturas de M-T14 revisadas con Hanken Grotesk en 320, 375 y 430 dp, texto normal y al 200 %, áreas seguras y movimiento reducido. «Actualizar» tiene un objetivo táctil mínimo de 48 dp; los valores usan texto oscuro sobre superficie blanca.
- Contratos de listar, crear, renombrar, eliminar y asignar contrastados con el código local del backend. Se comprueba el `sellerId` del POST inicial y el `sellerId: null` del PATCH, sin reintentos automáticos.
- Casos cubiertos: nombres inválidos y conflictos, límite del servidor, aislamiento por cuenta/tienda, cierre de sesión, cambio a Taller, respuestas tardías, vendedor no disponible, compra simultánea, asignación lenta y vendedor eliminado en operaciones anteriores.
- Capturas revisadas con fuente real, estados de carga/error/vacío/datos, anchos de 320/430 dp, texto al 200 %, áreas seguras y formularios con teclado. Los modales se ajustan al contenido; las listas se desplazan cuando es necesario.
- Las comprobaciones no crean vendedores ni ventas reales en la cuenta. La publicación contra el backend y los casos entre dos teléfonos deben validarse con la lista anterior.

### Corrección de moneda — 14/11/2026

- Por confirmación del usuario, las métricas monetarias usan `currency_usd` y el resumen y desglose muestran USD. No se aplica un tipo de cambio ni se modifican importes, conteos o porcentajes.
- Actualizar el backend junto con la app. Una respuesta que todavía declare la unidad anterior queda no disponible; no se interpreta silenciosamente como USD. Las claves de caché del backend incluyen la unidad para evitar reutilizar respuestas con el contrato anterior.
- Validación local: 112 pruebas de reportes del backend y 59 de reportes/dashboard/arquitectura de Flutter aprobadas; TypeScript y `flutter analyze` sin incidencias. Auditoría de 553 archivos Dart sin hallazgos. Capturas revisadas a 320 y 430 dp, incluyendo texto al 200 % y movimiento reducido. No se ejecutaron nuevas compras ni se publicaron cambios en un servidor remoto durante esta corrección.

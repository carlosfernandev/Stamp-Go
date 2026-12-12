# Bloque B3 · Consulta de Eventos, Pago Simulado (8%) y Tickets QR (Asistente)

> **Índice del capítulo 03:** [03-requisitos-funcionales/README.md](./README.md) · **Anterior:** [B2 — Gestión de Eventos y Padrón](./B2-gestion-eventos-y-padron.md) · **Siguiente:** [B4 — Check-in Offline, Resiliencia y Sync](./B4-checkin-offline-resiliencia-y-sync.md)

## Resumen del bloque (`RF-009` a `RF-012`)

| ID | Título | Actor principal | Cobertura del reto | Pruebas |
| :--- | :--- | :--- | :--- | :--- |
| **RF-009** | Consultar listado y detalle de eventos en línea y sin conexión | Usuario autenticado | `RF04`, `RF05`, `RF07`, `RF10`, `RNF01` | `P02`, `P04`, `P05`, `P08`, `P09` |
| **RF-010** | Emitir y almacenar localmente ticket QR para evento gratuito | Asistente | `RF04`, `RF05`, `RF11` | `P02`, `P06` |
| **RF-011** | Ejecutar pago simbólico con tarjeta de prueba, comisión del 8% y emisión de ticket QR | Asistente | `RF04`, `RF05`, `RF11`, `RNF07`, `RNF08` | `P02`, `P06`, `P09`, `D02` |
| **RF-012** | Consultar listado y detalle de tickets propios con código QR en modo offline | Asistente | `RF05`, `RF06`, `RF07`, `RNF01` | `P04`, `P05` |

---

## RF-009 — Consultar catálogo y detalle de eventos con respaldo local

- **ID:** `RF-009`
- **Título:** Consultar listado y detalle de eventos en línea y sin conexión
- **Descripción:** El sistema debe permitir que cualquier usuario autenticado consulte el listado de eventos y el detalle completo de cada evento, obteniendo datos frescos del servidor cuando hay conexión o leyendo la última copia persistida en el dispositivo cuando no existe comunicación remota.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa; para consulta offline, debe haberse ejecutado al menos una sincronización exitosa previa.
  - *Postcondición:* El sistema muestra el listado (`S02`) y el detalle (`S04`/`S03`) indicando modalidad gratuita/pagada, precio base, comisión aplicable, fecha del evento, fecha de corte, estado y sello `lastSyncedAt`.
- **Flujo principal:**
  1. El usuario accede a `S02`.
  2. Si el servicio remoto está disponible, el repositorio obtiene la lista actualizada de eventos, la guarda de forma atómica en `local-store` con el nuevo `lastSyncedAt` y la renderiza.
  3. El usuario selecciona un evento para abrir su detalle en `S04` (o `S03` si es su creador).
- **Flujos alternativos y excepciones:**
  - *E1 — Dispositivo sin red o servidor inalcanzable:* El repositorio detecta la falla o ausencia de red dentro del timeout configurado, recupera los listados y detalles directamente desde `local-store` sin bloquear la pantalla y muestra el indicador de modo offline junto con la última fecha/hora sincronizada (`RF-014`).
- **Reglas de negocio:**
  - **RN-13:** Una falla al refrescar el catálogo remoto nunca debe vaciar los eventos previamente almacenados en `local-store`.
- **Criterios de aceptación:**
  - *Caso feliz en línea:* **Dado** un usuario autenticado con conexión al backend, **cuando** abre `S02` y selecciona un evento, **entonces** visualiza los datos actuales del servidor y la información queda persistida en disco.
  - *Caso feliz sin conexión:* **Dado** que el catálogo fue consultado previamente con éxito, **cuando** el dispositivo pasa a modo avión (o se detiene el backend) y el usuario reabre la app y navega entre `S02` y `S04`, **entonces** visualiza el listado y el detalle completos desde el almacenamiento local sin solicitudes exitosas al servidor.
- **Dependencias y trazabilidad:** Depende de `RF-003`, `RF-004` · Cumple `RF04`, `RF05`, `RF07`, `RF10`, `RNF01`, `RNF08` · Verificado en `P02`, `P04`, `P05`, `P08`, `P09`.

---

## RF-010 — Obtener ticket para evento gratuito antes de la fecha de corte

- **ID:** `RF-010`
- **Título:** Emitir y almacenar localmente ticket QR para evento gratuito
- **Descripción:** El sistema debe permitir que un asistente obtenga directamente un ticket digital con código QR único para un evento gratuito abierto antes de su fecha de corte, guardándolo de forma persistente en su teléfono.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa, conexión con el servidor, el evento es de modalidad `FREE`, se encuentra antes de `cutoffAt` (`OPEN`), posee cupo disponible y el asistente no posee ya un ticket emitido para ese mismo evento.
  - *Postcondición:* El servidor emite el ticket con un `qrToken` único e impredecible, descuenta un cupo disponible y el dispositivo persiste el ticket completo en `local-store`.
- **Flujo principal:**
  1. En `S04`, el asistente consulta un evento gratuito en estado `OPEN` y selecciona obtener entrada gratuita.
  2. La aplicación envía la solicitud de emisión al servicio remoto.
  3. El servidor verifica vigencia antes de `cutoffAt`, disponibilidad de cupo y unicidad por asistente/evento, genera el ticket con su `qrToken` criptográfico de alta entropía en estado `ISSUED` y lo persiste en `remote-db`.
  4. La aplicación recibe el ticket confirmado, lo almacena en `local-store` marcado como `CONFIRMED_SERVER` y navega al visor QR en `S05`.
- **Flujos alternativos y excepciones:**
  - *E1 — Fecha de corte vencida o cupos agotados:* El servidor rechaza la solicitud (`409`) informando que la lista de participantes ya cerró o que no quedan entradas disponibles.
  - *E2 — Ticket duplicado para el mismo usuario:* Si el asistente ya cuenta con un ticket para el evento, el servidor rechaza una nueva emisión y la app redirige al ticket existente.
  - *E3 — Sin conexión o fallo del servidor:* Se aplica degradación controlada (`RF-015`); no se genera ningún QR local provisional.
- **Reglas de negocio:**
  - **RN-14:** Cada asistente puede obtener como máximo un ticket por evento en la versión v1.0.
  - **RN-15:** En eventos gratuitos no se solicita formulario de tarjeta ni se aplica cargo ni comisión.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un evento gratuito en estado `OPEN` con cupo disponible y conexión activa, **cuando** el asistente solicita su ticket en `S04`, **entonces** el servidor emite el ticket sin pasos de pago, lo persiste localmente en el dispositivo y muestra su código QR en `S05`.
  - *Caso de error post-corte:* **Dado** un evento gratuito cuya `cutoffAt` ya expiró, **cuando** un asistente intenta obtener un ticket, **entonces** el sistema rechaza la emisión e informa que el registro del evento se encuentra cerrado.
- **Dependencias y trazabilidad:** Depende de `RF-009`, `RF-015` · Cumple `RF04`, `RF05`, `RF11` · Verificado en `P02`, `P06`.

---

## RF-011 — Procesar pago simulado con comisión del 8% y emitir ticket QR

- **ID:** `RF-011`
- **Título:** Ejecutar pago simbólico con tarjeta de prueba, comisión del 8% y emisión de ticket QR
- **Descripción:** El sistema debe permitir que un asistente adquiera un ticket para un evento pagado antes de la fecha de corte mediante un módulo simbólico de pago con tarjeta de prueba que calcula una comisión del 8% sobre el precio base y emite el ticket QR únicamente si el servidor aprueba la transacción simulada.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa, conexión con el servidor, el evento es `PAID`, se encuentra en estado `OPEN` con cupo disponible y el asistente no posee ticket previo para el evento.
  - *Postcondición:* Si el pago simulado es aprobado por el servidor, se registra la transacción simbólica con desglose (`basePrice`, `feeAmount = 8%`, `totalAmount`), se emite el ticket con `qrToken` único y se persiste en `local-store`; si es rechazado, no se emite ticket ni se descuenta cupo.
- **Flujo principal:**
  1. En `S04`, el asistente selecciona obtener entrada en un evento pagado abierto.
  2. El sistema presenta el resumen económico explícito: precio base de la entrada, **comisión de servicio del 8%** asumida por el asistente y monto total a pagar, aclarando visiblemente que se trata de un **entorno de pago simulado** donde no deben ingresarse tarjetas reales.
  3. El asistente completa los datos de una tarjeta de prueba (marca tipo Visa/Mastercard, número de prueba, titular de prueba, vencimiento `MM/AA` y código de prueba) o selecciona un escenario de tarjeta de prueba documentado (aprobación / rechazo).
  4. La aplicación transmite la orden de compra simulada al servicio remoto sin persistir números completos de tarjeta en el teléfono ni en el servidor.
  5. El servidor valida fecha de corte y cupo, evalúa las reglas deterministas del motor de pago simulado y, si resulta `APPROVED`, registra la orden simbólica (conservando solo metadatos no sensibles como marca y últimos 4 dígitos de prueba) y emite atómicamente el ticket en estado `ISSUED` con su `qrToken`.
  6. La aplicación guarda el ticket confirmado en `local-store` y presenta el comprobante simbólico junto con el código QR en `S05`.
- **Flujos alternativos y excepciones:**
  - *E1 — Rechazo simulado de la tarjeta de prueba:* Si la tarjeta de prueba ingresada corresponde a un escenario de rechazo (fondos insuficientes simulados, tarjeta vencida o bloqueada), el servidor registra el intento como `DECLINED`, mantiene intacto el cupo del evento, no genera ticket y retorna el motivo de rechazo para que el asistente pueda reintentar.
  - *E2 — Sin conexión, timeout o caída del servidor durante el pago:* Se aplica degradación controlada (`RF-015`); el sistema informa que no se obtuvo confirmación del servidor y nunca emite un ticket ni comunica pago aprobado sin respuesta explícita del backend.
- **Reglas de negocio:**
  - **RN-16:** La comisión de servicio en eventos pagados es exactamente del **8%** sobre el precio base del ticket (`comisión = redondear_centavos(precio_base × 0.08)`, `total = precio_base + comisión`) y la paga el asistente.
  - **RN-17:** Queda prohibido solicitar, procesar o almacenar datos de tarjetas bancarias reales o mover dinero real; la interfaz debe etiquetar explícitamente los campos como **datos de prueba simbólicos**.
  - **RN-18:** Solo una transacción simulada confirmada como `APPROVED` por el servidor puede originar un ticket válido con código QR.
- **Criterios de aceptación:**
  - *Caso feliz (aprobado):* **Dado** un evento pagado abierto con precio base `$25.00` (`2500` centavos) y conexión activa, **cuando** el asistente ingresa una tarjeta de prueba válida de aprobación y confirma en `S04`, **entonces** el sistema cobra simbólicamente `$27.00` (`$25.00` base + `$2.00` de comisión del 8%), el servidor aprueba la orden, emite el ticket con su QR y el asistente lo visualiza persistido en `S05`.
  - *Caso de rechazo simulado:* **Dado** el mismo evento pagado abierto, **cuando** el asistente utiliza una tarjeta de prueba configurada para rechazo, **entonces** el servidor responde `DECLINED`, no se descuenta cupo, no se crea ningún ticket QR y la pantalla informa el rechazo del pago simulado.
  - *Caso sin conectividad:* **Dado** el dispositivo sin conexión o el backend detenido, **cuando** el asistente intenta enviar el pago simulado en `S04`, **entonces** el sistema bloquea o informa fallo de comunicación sin confirmar compra ni generar QR.
- **Dependencias y trazabilidad:** Depende de `RF-009`, `RF-015` · Cumple `RF04`, `RF05`, `RF11`, `RNF07`, `RNF08` · Verificado en `P02`, `P06`, `P09`, `D02`.

---

## RF-012 — Consultar tickets propios y visualizar código QR sin conexión

- **ID:** `RF-012`
- **Título:** Consultar listado y detalle de tickets propios con código QR en modo offline
- **Descripción:** El sistema debe permitir que el asistente consulte sus tickets adquiridos y visualice en pantalla el código QR de ingreso sin requerir conexión a Internet ni solicitudes exitosas al servidor.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El asistente obtuvo previamente al menos un ticket confirmado (`RF-010` o `RF-011`) mientras tenía conexión y mantiene su sesión activa en el dispositivo (`RF-004`).
  - *Postcondición:* El sistema renderiza el listado de tickets del asistente y el código QR escaneable a partir de los datos guardados en `local-store`.
- **Flujo principal:**
  1. El asistente abre `S05` (Mis Tickets), incluso con el dispositivo en modo avión o tras haber cerrado y reabierto la aplicación sin red.
  2. El sistema consulta `local-store` filtrando por el identificador del usuario autenticado y muestra sus tickets con nombre del evento, fecha, lugar, estado conocido (`ISSUED` o `USED`) y sello `lastSyncedAt`.
  3. El asistente selecciona un ticket y el sistema genera/renderiza localmente en pantalla la imagen del código QR a partir del payload persistido, junto con el código legible de respaldo del ticket.
- **Flujos alternativos y excepciones:**
  - *E1 — Usuario sin tickets almacenados:* El sistema muestra un estado vacío informativo indicando que aún no posee entradas registradas en el dispositivo.
- **Reglas de negocio:**
  - **RN-19:** El renderizado gráfico del código QR debe ejecutarse 100% en el cliente móvil a partir del token almacenado localmente, sin depender de APIs externas de generación de imágenes QR.
- **Criterios de aceptación:**
  - *Caso feliz offline:* **Dado** un asistente que obtuvo un ticket y luego activó el modo avión, cerró completamente StampGo y volvió a abrirla, **cuando** ingresa a `S05` y selecciona su entrada, **entonces** el sistema muestra el detalle del evento y renderiza el código QR completo y escaneable sin realizar peticiones exitosas a la red.
  - *Caso sin entradas:* **Dado** un usuario autenticado sin tickets adquiridos que navega en modo avión a `S05`, **cuando** carga la pantalla, **entonces** visualiza el mensaje de lista vacía sin errores ni bloqueos.
- **Dependencias y trazabilidad:** Depende de `RF-004`, `RF-010`, `RF-011` · Cumple `RF05`, `RF06`, `RF07`, `RNF01` · Verificado en `P04`, `P05`.

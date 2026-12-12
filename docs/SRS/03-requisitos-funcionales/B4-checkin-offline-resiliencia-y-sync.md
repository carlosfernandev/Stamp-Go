# Bloque B4 · Check-in QR Offline, Conectividad, Degradación Controlada y Sincronización

> **Índice del capítulo 03:** [03-requisitos-funcionales/README.md](./README.md) · **Anterior:** [B3 — Catálogo, Pagos y Tickets QR](./B3-catalogo-pagos-y-tickets-qr.md) · **Plan de pruebas:** [05-plan-de-pruebas.md](../05-plan-de-pruebas.md)

## Resumen del bloque (`RF-013` a `RF-016`)

| ID | Título | Actor principal | Cobertura del reto | Pruebas |
| :--- | :--- | :--- | :--- | :--- |
| **RF-013** | Escanear, validar y marcar como usado cada código QR contra el padrón local | Organizador creador | `RF05`, `RF07`, Nivel 3 Offline First, `RNF01`, `RNF08` | `P03`, `P04`, `P05`, `P07`, `D01` |
| **RF-014** | Mostrar estado actual de conectividad/servidor y fecha de última actualización exitosa | Usuario | `RF08`, `RF10`, `RNF02`, `RNF08` | `P03`, `P09` |
| **RF-015** | Gestionar con degradación controlada las operaciones dependientes de confirmación remota | Usuario | `RF11`, `RNF02`, `RNF06`, `RNF08` | `P06`, `P09` |
| **RF-016** | Sincronizar ingresos offline pendientes y refrescar datos locales al recuperar comunicación | Usuario autenticado | `RF09`, `RF10`, `RNF02`, `RNF08` | `P07`, `P08`, `P10` |

---

## RF-013 — Validar e invalidar código QR en puerta sin conexión

- **ID:** `RF-013`
- **Título:** Escanear, validar y marcar como usado cada código QR contra el padrón local
- **Descripción:** El sistema debe permitir que el organizador creador del evento escanee los códigos QR de los asistentes en la puerta y los valide e invalide localmente sin conexión a Internet utilizando la lista cerrada descargada en su teléfono.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario autenticado es el creador del evento y descargó previamente el padrón cerrado (`RF-008`) en el almacenamiento persistente de su dispositivo.
  - *Postcondición:* Si el código QR es válido y no fue usado, su registro local cambia atómicamente a `USED` con marca temporal `checkedInAt` y se encola un evento local `PENDING_SYNC`; si ya fue usado o es inválido, se rechaza el acceso sin alterar estados previos.
- **Flujo principal:**
  1. El organizador abre `S06` (Escáner y Control de Check-in) sobre su evento con padrón descargado, con o sin conexión a Internet.
  2. La pantalla muestra los contadores locales en tiempo real: total en padrón, asistentes ingresados (`USED`), pendientes por ingresar (`ISSUED`) e ingresos pendientes de sincronizar (`PENDING_SYNC`).
  3. El organizador apunta la cámara al código QR presentado por el asistente.
  4. El sistema decodifica localmente el payload del QR y busca el `qrToken` dentro del padrón local de ese evento específico.
  5. Al encontrar el registro en estado `ISSUED`, el sistema ejecuta una transacción local en disco: cambia el estado a `USED`, registra `checkedInAt` (ISO-8601 UTC), inserta la operación en la cola persistente `PENDING_SYNC` y muestra confirmación visual/sonora de **INGRESO VÁLIDO** con el nombre del asistente.
- **Flujos alternativos y excepciones:**
  - *E1 — Reutilización de código QR (doble escaneo):* Si el `qrToken` existe en el padrón local pero su estado ya es `USED`, el sistema rechaza inmediatamente el ingreso mostrando alerta de **TICKET YA UTILIZADO** junto con el nombre del titular y la hora exacta (`checkedInAt`) en que ingresó previamente.
  - *E2 — Código QR inexistente, adulterado o de otro evento:* Si el payload no coincide con ningún `qrToken` del padrón local del evento activo, el sistema muestra alerta de **TICKET INVÁLIDO / NO PERTENECE AL EVENTO**.
  - *E3 — Cierre de la app tras escaneos offline:* Si la aplicación se cierra o el teléfono se reinicia antes de recuperar Internet, todos los tickets marcados como `USED` y la cola `PENDING_SYNC` se conservan intactos en disco.
- **Reglas de negocio:**
  - **RN-20:** Solo existe un punto autorizado de check-in por evento (la sesión del usuario creador en su dispositivo con el padrón descargado), eliminando condiciones de carrera entre múltiples porteros.
  - **RN-21:** Un ticket marcado como `USED` no puede volver al estado `ISSUED`.
- **Criterios de aceptación:**
  - *Caso feliz (primer escaneo offline):* **Dado** el dispositivo del organizador en modo avión con el padrón descargado y un ticket `T-01` en estado `ISSUED`, **cuando** el organizador escanea el QR de `T-01` en `S06`, **entonces** el sistema muestra ingreso aprobado con el nombre del asistente, persiste `T-01` como `USED` en disco e incrementa el contador de ingresados y de pendientes de sincronización.
  - *Caso de error por reutilización (segundo escaneo):* **Dado** que `T-01` ya fue escaneado y marcado como `USED` en el padrón local, **cuando** se vuelve a escanear el mismo QR (incluso tras cerrar y reabrir la app sin conexión), **entonces** el sistema rechaza el ingreso e informa que el ticket ya fue utilizado indicando la hora del primer ingreso.
  - *Caso de error por QR ajeno o falso:* **Dado** un código QR arbitrario o emitido para otro evento distinto, **cuando** el organizador lo escanea en `S06`, **entonces** el sistema rechaza el acceso informando que el código no pertenece al padrón del evento.
- **Dependencias y trazabilidad:** Depende de `RF-004`, `RF-008` · Cumple `RF05`, `RF07`, Nivel 3 Offline First, `RNF01`, `RNF08` · Verificado en `P03`, `P04`, `P05`, `P07`, `D01`.

---

## RF-014 — Notificar estado de conectividad, disponibilidad remota y última actualización

- **ID:** `RF-014`
- **Título:** Mostrar estado actual de conectividad/servidor y fecha de última actualización exitosa
- **Descripción:** El sistema debe permitir que el usuario identifique en todo momento si el dispositivo carece de conexión a Internet, si el servicio remoto se encuentra fuera de servicio y cuál es la fecha y hora exactas de la última actualización exitosa de la información consultada.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* La aplicación se encuentra activa en cualquiera de las pantallas `S01`–`S06`.
  - *Postcondición:* La interfaz exhibe un indicador no bloqueante del estado de comunicación (`ONLINE`, `OFFLINE_NO_NETWORK` o `REMOTE_UNAVAILABLE`) y, en toda vista de datos (`S02`, `S03`, `S04`, `S05`, `S06`), muestra el sello legible `Última actualización: YYYY-MM-DD HH:mm:ss` más el estado de confirmación (`Confirmado por servidor` vs. `Pendiente de sincronizar`).
- **Flujo principal:**
  1. El monitor `connectivity-probe` observa cambios en las interfaces de red del dispositivo y el resultado de salud/operaciones hacia `remote-api`.
  2. Cuando hay red y el backend responde dentro del umbral configurado, la interfaz refleja estado en línea y muestra la marca temporal de la última sincronización exitosa de cada vista.
  3. Cuando el dispositivo entra en modo avión o pierde Wi-Fi y datos móviles, la interfaz muestra de inmediato el indicador **Sin conexión a Internet — Modo local activo**.
  4. Cuando el dispositivo tiene Internet activo pero `remote-api` devuelve error de conexión, timeout o estado `5xx`, la interfaz diferencia explícitamente la condición mostrando **Servidor temporalmente no disponible — Operando con datos locales**.
- **Flujos alternativos y excepciones:**
  - *E1 — Recurso nunca sincronizado previamente:* Si una vista aún no tiene ninguna descarga previa en `local-store`, el sello indica `Sin sincronización previa`.
- **Reglas de negocio:**
  - **RN-22:** El sistema debe diferenciar visualmente entre datos confirmados por el servidor (`CONFIRMED_SERVER` / `SYNCED`) y registros locales aún no confirmados (`PENDING_SYNC`), cumpliendo `RNF08`.
- **Criterios de aceptación:**
  - *Caso pérdida de red del dispositivo:* **Dado** el usuario navegando en `S02` con datos previamente sincronizados, **cuando** activa el modo avión, **entonces** la aplicación muestra el banner de ausencia de conexión a Internet y conserva visible la fecha y hora exacta de la última actualización exitosa.
  - *Caso caída del backend con Internet activo:* **Dado** el dispositivo conectado a Wi-Fi o datos móviles mientras el servicio backend está detenido, **cuando** la aplicación intenta comunicarse con el servidor, **entonces** informa específicamente que el servicio remoto no está disponible y mantiene accesibles los datos locales con su sello de última actualización.
- **Dependencias y trazabilidad:** Depende de `RF-001` · Cumple `RF08`, `RF10`, `RNF02`, `RNF08` · Verificado en `P03`, `P09`.

---

## RF-015 — Aplicar degradación controlada en operaciones que requieren servidor

- **ID:** `RF-015`
- **Título:** Gestionar con degradación controlada las operaciones dependientes de confirmación remota
- **Descripción:** El sistema debe impedir que las operaciones cuya autoridad reside en el servidor se presenten como exitosas cuando no existe conexión o cuando el backend falla, informando al usuario la causa real sin bloquear la interfaz ni corromper el estado local.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario intenta ejecutar una operación con autoridad remota: registro/login inicial (`RF-003`), creación de evento (`RF-006`), ajuste de fecha de corte (`RF-007`), descarga de padrón (`RF-008`) u obtención/compra simulada de ticket (`RF-010`, `RF-011`).
  - *Postcondición:* Ante ausencia de red, timeout finito agotado o respuesta de error del servidor, la operación queda rechazada/abortada limpiamente, el almacenamiento local permanece íntegro y el usuario recibe retroalimentación explícita con opción de reintentar cuando se recupere el servicio.
- **Flujo principal:**
  1. Si `connectivity-probe` detecta ausencia total de red en el dispositivo antes del envío, el sistema deshabilita o intercepta la acción remota e informa de inmediato que esa operación específica requiere conexión con el servidor, manteniendo habilitadas todas las consultas locales y el check-in offline.
  2. Si hay red aparente pero el servidor falla o no responde dentro del tiempo máximo de espera configurado (`timeout` finito, ej. `8 segundos`), el sistema cancela el indicador de carga, preserva el formulario sin cerrar la aplicación y notifica que el servidor no confirmó la operación.
- **Flujos alternativos y excepciones:**
  - *E1 — Respuesta inválida o malformada del servidor:* El cliente captura el error de validación de contrato, descarta la escritura local parcial y registra el incidente en el log local sin exponer secretos (`RNF02`, `RNF10`).
- **Reglas de negocio:**
  - **RN-23:** Ninguna operación de emisión de ticket, pago simulado con comisión del 8% o creación/modificación de evento puede mostrar mensaje de éxito ni generar registros locales confirmados sin haber recibido confirmación HTTP `2xx` válida del servidor.
- **Criterios de aceptación:**
  - *Caso intento de compra simulada sin conexión:* **Dado** un asistente en modo avión consultando en `S04` un evento pagado cacheado localmente, **cuando** intenta adquirir un ticket con pago simulado, **entonces** el sistema informa que la compra y emisión del QR requieren confirmación del servidor y no genera ningún ticket ni cargo simulado exitoso.
  - *Caso caída del backend durante creación de evento:* **Dado** el dispositivo con Internet activo pero el backend detenido, **cuando** un organizador envía el formulario de nuevo evento en `S03`, **entonces** el indicador de carga finaliza al cumplirse el timeout finito, se informa la indisponibilidad del servidor y no aparece ningún evento falso en `S02`.
- **Dependencias y trazabilidad:** Depende de `RF-014` · Cumple `RF11`, `RNF02`, `RNF06`, `RNF08` · Verificado en `P06`, `P09`.

---

## RF-016 — Actualizar datos locales y sincronizar check-ins al restablecer conexión

- **ID:** `RF-016`
- **Título:** Sincronizar ingresos offline pendientes y refrescar datos locales al recuperar comunicación
- **Descripción:** El sistema debe permitir actualizar los datos locales desde el servidor y sincronizar de forma automática o manual los registros de check-in capturados offline cuando se restablezca la comunicación con el servicio remoto.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa y se restablece la comunicación entre el dispositivo y `remote-api`.
  - *Postcondición:* Los registros de check-in en estado `PENDING_SYNC` se persisten de forma idempotente en `remote-db` y pasan localmente a `SYNCED`; los listados y detalles locales de eventos y tickets reflejan los cambios del servidor y actualizan su sello `lastSyncedAt`.
- **Flujo principal:**
  1. Al detectarse recuperación de conectividad con el backend (o cuando el usuario acciona manualmente el control de actualizar/sincronizar en `S02`, `S03`, `S05` o `S06`), el coordinador `offline-repository` inicia el ciclo de reconciliación.
  2. Si existen registros de check-in en la cola local `PENDING_SYNC`, el sistema envía el lote al servidor incluyendo `eventId`, `ticketId`, `qrToken`, `checkedInAt` y `operationId`.
  3. El servidor procesa cada ingreso de manera **idempotente** (si un `ticketId` ya había sido sincronizado en un intento previo interrumpido, confirma sin error duplicado), actualiza `remote-db` y retorna el acuse de confirmación por ítem.
  4. La aplicación marca los ingresos confirmados como `SYNCED`, consulta la versión fresca de eventos/tickets/padrón desde el servidor, actualiza atómicamente `local-store` y refresca la marca `lastSyncedAt` visible en pantalla.
- **Flujos alternativos y excepciones:**
  - *E1 — Corte de red durante la sincronización:* Los ítems no confirmados permanecen en `PENDING_SYNC` en disco sin perderse ni duplicarse, listos para el siguiente reintento manual o automático.
- **Reglas de negocio:**
  - **RN-24:** El servidor debe conservar el timestamp `checkedInAt` real en que el asistente pasó por puerta, diferenciándolo del timestamp `syncedAt` en que llegó la sincronización.
  - **RN-25:** Reenviar el mismo lote de check-ins dos veces por reintento de red debe producir exactamente el mismo estado final en `remote-db` (idempotencia).
- **Criterios de aceptación:**
  - *Caso feliz de sincronización de puerta y refresco:* **Dado** un organizador que registró 10 ingresos QR en modo avión (`PENDING_SYNC`) y un cambio efectuado en un evento en el servidor, **cuando** desactiva el modo avión (o acciona actualizar con el backend restablecido), **entonces** los 10 ingresos pasan a `SYNCED` en el servidor y en la app, los cambios del servidor se reflejan en `local-store` y se actualiza la fecha/hora `lastSyncedAt`.
  - *Caso de reconexión tras caída del backend:* **Dado** que el backend estuvo detenido (`P09`) y vuelve a estar operativo (`P10`), **cuando** el usuario pulsa actualizar en la aplicación sin reinstalarla, **entonces** la comunicación se restablece y los datos locales se sincronizan con éxito.
- **Dependencias y trazabilidad:** Depende de `RF-008`, `RF-009`, `RF-013`, `RF-014` · Cumple `RF09`, `RF10`, `RNF02`, `RNF08` · Verificado en `P07`, `P08`, `P10`.

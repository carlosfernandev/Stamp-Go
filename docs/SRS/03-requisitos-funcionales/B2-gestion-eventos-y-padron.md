# Bloque B2 · Gestión de Eventos, Fecha de Corte y Padrón (Organizador)

> **Índice del capítulo 03:** [03-requisitos-funcionales/README.md](./README.md) · **Anterior:** [B1 — Base Móvil y Sesión](./B1-base-movil-y-sesion.md) · **Siguiente:** [B3 — Catálogo, Pagos y Tickets QR](./B3-catalogo-pagos-y-tickets-qr.md)

## Resumen del bloque (`RF-006` a `RF-008`)

| ID | Título | Actor principal | Cobertura del reto | Pruebas |
| :--- | :--- | :--- | :--- | :--- |
| **RF-006** | Crear evento gratuito o pagado definiendo fecha de corte | Organizador | `RF04`, `RF11` | `P02`, `P06`, `P08`, `P09` |
| **RF-007** | Modificar la fecha de corte de un evento dentro de un margen acotado (`±24 h`) | Organizador creador | `RF04`, `RF11`, `RNF08` | `P08` |
| **RF-008** | Cerrar lista por fecha de corte y descargar padrón de participantes al dispositivo | Organizador creador | `RF04`, `RF05`, `RF10`, `RNF08` | `P02`, `P05` |

---

## RF-006 — Crear evento gratuito o pagado con fecha de corte

- **ID:** `RF-006`
- **Título:** Crear evento gratuito o pagado definiendo fecha de corte
- **Descripción:** El sistema debe permitir que un usuario autenticado cree un evento gratuito o pagado definiendo título, descripción, lugar, fecha/hora del evento, fecha/hora de corte, cupo máximo y precio base para habilitar la emisión controlada de tickets.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa y conectividad disponible con el servicio remoto.
  - *Postcondición:* El evento queda persistido en `remote-db` bajo la propiedad del usuario creador (rol Organizador), se almacena en la caché local y queda disponible en el catálogo hasta su fecha de corte.
- **Flujo principal:**
  1. En `S02`, el usuario selecciona crear nuevo evento y abre el formulario de `S03`.
  2. El usuario ingresa título, descripción, ubicación, fecha/hora de inicio (`startsAt`), fecha/hora de corte (`cutoffAt`), cupo máximo (`capacity >= 1`) y modalidad (`FREE` con precio `0` o `PAID` con precio base mayor a `0`).
  3. Si selecciona modalidad `PAID`, el sistema muestra de forma informativa la comisión del `8%` que asumirá cada asistente sobre el precio base.
  4. El usuario envía la solicitud; el servicio remoto valida las reglas temporales y persiste el evento en estado `OPEN`.
  5. El sistema actualiza `local-store` con el evento confirmado y su sello `lastSyncedAt`.
- **Flujos alternativos y excepciones:**
  - *E1 — Fechas incoherentes o valores fuera de rango:* Si `cutoffAt` no es futura o es posterior a `startsAt`, o si el precio en un evento pagado es menor o igual a cero, el sistema rechaza la operación indicando el campo inválido.
  - *E2 — Sin conexión o fallo del servidor:* El sistema aplica degradación controlada (`RF-015`) e impide guardar el evento como creado hasta recibir confirmación del servidor.
- **Reglas de negocio:**
  - **RN-08:** Todo evento tiene un único creador inmutable, quien es el único actor autorizado para administrarlo y realizar su check-in.
  - **RN-09:** La fecha de corte (`cutoffAt`) debe ser estrictamente anterior o igual a la fecha de inicio del evento (`startsAt`).
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un usuario autenticado con conexión al servidor, **cuando** registra en `S03` un evento pagado con precio base `$10.00`, cupo `50` y `cutoffAt` anterior a `startsAt`, **entonces** el servidor persiste el evento con estado `OPEN`, retorna su identificador y el evento aparece en `S02`.
  - *Caso de error de validación:* **Dado** un formulario donde `cutoffAt` es posterior a `startsAt`, **cuando** el organizador intenta crear el evento, **entonces** el sistema rechaza el envío e informa que la fecha de corte debe anteceder al inicio del evento.
  - *Caso de error sin servidor:* **Dado** el dispositivo en modo avión o con el backend caído, **cuando** el organizador intenta publicar un evento, **entonces** el sistema informa indisponibilidad remota y no inserta un evento confirmado ficticio.
- **Dependencias y trazabilidad:** Depende de `RF-003`, `RF-015` · Cumple `RF04`, `RF11` · Verificado en `P02`, `P06`, `P08`, `P09`.

---

## RF-007 — Ajustar fecha de corte del evento dentro del margen permitido

- **ID:** `RF-007`
- **Título:** Modificar la fecha de corte de un evento dentro de un margen acotado
- **Descripción:** El sistema debe permitir que el organizador creador mueva la fecha de corte de su evento dentro de un margen máximo de 24 horas respecto a la fecha de corte original para adaptar el cierre de inscripciones ante imprevistos operativos.
- **Prioridad:** Media
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario autenticado es el creador del evento, el evento no ha iniciado check-in en puerta y existe conexión con el servidor remoto.
  - *Postcondición:* El servidor actualiza `cutoffAt` (y reabre o cierra el estado `OPEN` / `CUTOFF_CLOSED` según la hora actual del servidor) y el dispositivo actualiza su copia local.
- **Flujo principal:**
  1. El organizador abre la administración de su evento en `S03` y selecciona ajustar fecha de corte.
  2. El organizador elige una nueva fecha/hora de corte.
  3. El servicio remoto verifica que la diferencia absoluta respecto al `originalCutoffAt` sea menor o igual a `24 horas` y que la nueva fecha no supere `startsAt`.
  4. El servidor persiste el cambio, recalcula el estado de inscripción del evento y retorna el evento actualizado.
  5. La aplicación actualiza `local-store` y `lastSyncedAt`.
- **Flujos alternativos y excepciones:**
  - *E1 — Ajuste fuera del margen de ±24 horas o posterior al evento:* El servidor rechaza la actualización con código `422` detallando el límite permitido.
  - *E2 — Padrón ya con check-ins registrados:* Si ya existen ingresos registrados o sincronizados para el evento, el servidor bloquea la reapertura de la fecha de corte para preservar la integridad del padrón cerrado.
  - *E3 — Fallo de red o servidor:* Se aplica degradación controlada (`RF-015`) manteniendo intacto el `cutoffAt` previo.
- **Reglas de negocio:**
  - **RN-10:** El margen máximo acumulado para desplazar `cutoffAt` es de `±24 horas` respecto al `originalCutoffAt` registrado al crear el evento, sin sobrepasar `startsAt`.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un evento propio sin check-ins iniciados cuya fecha de corte original es `2026-12-20T18:00Z` y cuyo inicio es `2026-12-21T20:00Z`, **cuando** el organizador solicita mover el corte a `2026-12-21T12:00Z` (`+18 h`), **entonces** el servidor confirma el cambio y actualiza el evento local.
  - *Caso de error fuera de margen:* **Dado** el mismo evento, **cuando** el organizador intenta desplazar el corte `+36 horas`, **entonces** el sistema rechaza la operación e informa que excede el margen máximo de 24 horas.
- **Dependencias y trazabilidad:** Depende de `RF-006`, `RF-015` · Cumple `RF04`, `RF11`, `RNF08` · Verificado en `P08`.

---

## RF-008 — Descargar y persistir lista cerrada de participantes tras el corte

- **ID:** `RF-008`
- **Título:** Cerrar lista por fecha de corte y descargar padrón de participantes al dispositivo
- **Descripción:** El sistema debe permitir que el organizador creador descargue y almacene persistentemente en su teléfono la lista definitiva de tickets emitidos una vez cumplida la fecha de corte para habilitar la consulta y el check-in sin conexión en puerta.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario autenticado es el creador del evento, la hora actual del servidor alcanzó o superó `cutoffAt` (estado `CUTOFF_CLOSED`) y existe conexión con el servicio remoto.
  - *Postcondición:* El padrón completo de participantes y sus identificadores QR válidos queda almacenado de forma atómica en `local-store` junto con la marca `rosterDownloadedAt`, habilitando la pantalla `S06` sin conexión.
- **Flujo principal:**
  1. Al cumplirse `cutoffAt`, el servidor bloquea toda nueva emisión de tickets para el evento y expone el evento en estado `CUTOFF_CLOSED`.
  2. El organizador abre `S03` con conexión a Internet, visualiza el total de participantes inscritos y pulsa descargar lista para check-in offline.
  3. El servidor verifica que el solicitante sea el creador del evento y que la lista esté cerrada, y retorna el padrón completo (`ticketId`, `qrToken`, nombre/correo del asistente, estado actual `ISSUED` o `USED` y `checkedInAt` si existiera).
  4. La aplicación guarda el padrón completo en una transacción local en disco, preserva cualquier ingreso local `PENDING_SYNC` no enviado aún y actualiza `rosterDownloadedAt` y `lastSyncedAt`.
- **Flujos alternativos y excepciones:**
  - *E1 — Intento de descarga definitiva antes de la fecha de corte:* Antes de `cutoffAt`, el organizador puede consultar en línea los inscritos parciales, pero el sistema indica que la descarga del padrón definitivo para check-in offline requiere que se cumpla la fecha de corte (o que el organizador adelante el corte a la hora actual dentro del margen de `RF-007`).
  - *E2 — Interrupción de red a mitad de la descarga:* Si la petición falla o queda truncada, la escritura local se aborta sin corromper ni borrar una descarga válida previa (`RNF08`).
- **Reglas de negocio:**
  - **RN-11:** Ningún ticket nuevo puede emitirse después de que el evento entra en estado `CUTOFF_CLOSED`, garantizando que el padrón descargado por el organizador contenga el 100% de entradas válidas existentes.
  - **RN-12:** Solo el usuario creador del evento puede descargar el padrón con los `qrToken` de validación.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un evento propio cuya fecha de corte ya se cumplió con 25 tickets emitidos y conexión activa, **cuando** el organizador descarga el padrón en `S03`, **entonces** los 25 registros quedan persistidos en disco, se muestra la fecha/hora exacta de descarga y `S06` queda habilitada en modo avión.
  - *Caso de error antes del corte:* **Dado** un evento cuya fecha de corte aún no se cumple, **cuando** el organizador intenta descargar el padrón cerrado de puerta, **entonces** el sistema bloquea la descarga definitiva e informa la fecha y hora restantes para el cierre.
- **Dependencias y trazabilidad:** Depende de `RF-006`, `RF-015` · Cumple `RF04`, `RF05`, `RF10`, `RNF08` · Verificado en `P02`, `P05`.

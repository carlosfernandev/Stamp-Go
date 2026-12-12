# 02. Flujos Offline First, Secuencias y Resiliencia

> **Referencias:** [CONTEXTO.md](../../CONTEXTO.md) · [SRS/03-requisitos-funcionales/README.md](../SRS/03-requisitos-funcionales/README.md) · [SRS/05-plan-de-pruebas.md](../SRS/05-plan-de-pruebas.md) · [ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) · [ADR-004](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md)

---

## 2.1 Máquinas de estado del dominio y de conectividad

### Ciclo de vida del Ticket QR y su sincronización en puerta

```mermaid
stateDiagram-v2
    [*] --> DECLINED_NO_TICKET: Pago simulado rechazado (D02)
    [*] --> ISSUED_CONFIRMED: Emisión confirmada por servidor (FREE o PAID +8%)
    ISSUED_CONFIRMED --> USED_PENDING_SYNC: Primer escaneo QR válido en S06 (online u offline)
    USED_PENDING_SYNC --> USED_PENDING_SYNC: Escaneo repetido -> Rechazo TICKET YA UTILIZADO (D01)
    USED_PENDING_SYNC --> USED_SYNCED: Lote confirmado por POST /checkins/sync (P07 / P10)
    USED_SYNCED --> USED_SYNCED: Escaneo repetido -> Rechazo TICKET YA UTILIZADO (D01)
```

### Tabla consolidada de estados observables

| Dimensión | Estado | Dónde vive | Significado operativo |
| :--- | :--- | :--- | :--- |
| **Evento** | `OPEN` | PostgreSQL + SQLite caché | `now < cutoff_at` y existe cupo; permite emitir tickets gratuitos o pagados (`+8%`). |
| **Evento** | `CUTOFF_CLOSED` | PostgreSQL + SQLite caché | `now >= cutoff_at`; bloquea toda nueva emisión de tickets y habilita al creador la descarga del padrón cerrado (`RF-008`). |
| **Ticket / Sync** | `ISSUED` (`CONFIRMED_SERVER`) | PostgreSQL + SQLite (`my_tickets` / padrón) | Ticket válido aún no utilizado en puerta; su QR es renderizable 100% offline en `S05`. |
| **Ticket / Sync** | `USED` (`PENDING_SYNC`) | SQLite del organizador (`closed_roster_entries` + `checkin_sync_queue`) | Ingreso validado en puerta sin confirmar aún en `stampgo-db`; bloquea reutilización local de inmediato. |
| **Ticket / Sync** | `USED` (`SYNCED`) | PostgreSQL + SQLite | Ingreso reconciliado de forma persistente e idempotente con el servidor (`RF-016`). |
| **Conectividad** | `ONLINE` | `ConnectivityProbe` (móvil) | Interfaz de red activa y `stampgo-api` responde salud/operaciones dentro del timeout. |
| **Conectividad** | `OFFLINE_NO_NETWORK` | `ConnectivityProbe` (móvil) | Modo avión o sin Wi-Fi/datos (`P03`); lectura local y check-in activos, escrituras remotas bloqueadas (`RF-015`). |
| **Conectividad** | `REMOTE_UNAVAILABLE` | `ConnectivityProbe` (móvil) | Red activa pero `stampgo-api` caído, inalcanzable, con timeout o `5xx` (`P09`); opera con datos locales sin cerrarse. |

---

## 2.2 Secuencia 1 — Compra simulada (`+8%`), emisión QR y degradación controlada (`P02`, `P06`, `D02`)

```mermaid
sequenceDiagram
    autonumber
    actor A as Asistente
    participant UI as Flutter UI (S04 / S05)
    participant Repo as TicketRepository
    participant Probe as ConnectivityProbe
    participant API as FastAPI (stampgo-api)
    participant DB as PostgreSQL (stampgo-db)
    participant SQL as SQLite (local-store)

    A->>UI: Selecciona evento PAID ($25.00 = 2500 cts)
    UI->>UI: Muestra desglose entero: Base 2500 + Comisión 8% (200) = 2700 cts
    A->>UI: Ingresa tarjeta simbólica de prueba y confirma
    UI->>Repo: purchaseSimulatedTicket(eventId, testCardInput)
    Repo->>Probe: checkState()

    alt Sin red (P06) o Backend caído (P09)
        Probe-->>Repo: OFFLINE_NO_NETWORK / REMOTE_UNAVAILABLE
        Repo-->>UI: ControlledDegradationFailure (RF-015)
        UI-->>A: Informa que el pago y emisión requieren confirmación del servidor (0 tickets creados)
    else En línea con servidor operativo (P02 / D02)
        Probe-->>Repo: ONLINE
        Repo->>API: POST /api/v1/events/{eventId}/tickets/purchase (timeout 8s)
        rect rgb(230, 245, 255)
            Note over API,DB: Transacción ACID en PostgreSQL
            API->>DB: SELECT event FOR UPDATE (verifica OPEN, now < cutoff_at y cupo > 0)
            API->>API: Evalúa perfil de tarjeta de prueba en memoria (descarta PAN/CVV)
            alt Tarjeta de prueba rechazada (D02)
                API->>DB: INSERT simulated_payments (status='DECLINED', total=2700)
                API-->>Repo: HTTP 402 / 422 PaymentDeclined (cupo intacto, sin ticket)
                Repo-->>UI: Muestra rechazo simulado para reintentar
            else Tarjeta de prueba aprobada
                API->>API: Genera qr_token CSPRNG 256 bits (secrets.token_urlsafe(32))
                API->>DB: INSERT simulated_payments (status='APPROVED', base=2500, fee=200, total=2700)
                API->>DB: INSERT tickets (status='ISSUED', qr_token) + UPDATE events.issued_count + 1
                API-->>Repo: HTTP 201 Created (Ticket + payload QR + timestamps)
            end
        end
        opt Emisión HTTP 201 confirmada
            rect rgb(235, 252, 240)
                Note over Repo,SQL: Transacción ACID en SQLite del Asistente
                Repo->>SQL: UPSERT my_tickets (CONFIRMED_SERVER) + sync_metadata.last_synced_at
            end
            Repo-->>UI: Ticket confirmado listo para modo offline
            UI-->>A: Navega a S05 y renderiza QR localmente sobre lienzo claro
        end
    end
```

---

## 2.3 Secuencia 2 — Descarga de padrón post-corte, check-in QR en modo avión y sincronización idempotente (`P03`–`P07`, `D01`)

```mermaid
sequenceDiagram
    autonumber
    actor O as Organizador (Creador)
    participant UI as Flutter UI (S03 / S06)
    participant Repo as CheckinRepository
    participant SQL as SQLite (local-store)
    participant API as FastAPI (stampgo-api)
    participant DB as PostgreSQL (stampgo-db)

    Note over O,DB: Fase A — Con conexión tras cumplirse cutoff_at (RF-008)
    O->>UI: Pulsa "Descargar padrón cerrado" en S03
    UI->>Repo: downloadClosedRoster(eventId)
    Repo->>API: GET /api/v1/events/{eventId}/roster (Bearer JWT creador)
    API->>DB: Verifica creator_id == user.id y now >= cutoff_at (marca CUTOFF_CLOSED)
    DB-->>API: Lista completa de tickets (ticket_id, qr_token, attendee_name, status)
    API-->>Repo: HTTP 200 OK (closedRoster + serverTimestamp)
    rect rgb(235, 252, 240)
        Repo->>SQL: Transacción SQLite: guarda closed_roster_entries preservando PENDING_SYNC locales
    end
    Repo-->>UI: Padrón persistido (habilita S06 offline)

    Note over O,SQL: Fase B — En puerta con Modo Avión + cierre y arranque en frío (P03, P04, P05, D01)
    O->>UI: Activa Modo Avión, cierra la app por completo, la reabre y entra a S06
    UI->>Repo: scanQrPayload(rawQrString)
    Repo->>Repo: Valida esquema JSON (v=1, eventId, ticketId, qrToken) sin lanzar excepciones
    Repo->>SQL: SELECT status, checked_in_at FROM closed_roster_entries WHERE event_id=? AND qr_token=?
    alt Primer escaneo válido (status == ISSUED)
        rect rgb(235, 252, 240)
            Repo->>SQL: UPDATE closed_roster_entries SET status='USED', checked_in_at=nowUtc
            Repo->>SQL: INSERT checkin_sync_queue (operation_id=uuid4, ticket_id, checked_in_at, 'PENDING_SYNC')
        end
        Repo-->>UI: Verdict.VALID (nombre del asistente, +1 ingresado, +1 pendiente sync)
    else Segundo escaneo del mismo QR (status == USED · D01)
        Repo-->>UI: Verdict.ALREADY_USED (rechaza e informa checked_in_at original)
    else QR no existe o pertenece a otro evento
        Repo-->>UI: Verdict.INVALID (rechaza sin modificar SQLite)
    end

    Note over O,DB: Fase C — Reconexión y sincronización idempotente (P07 / P10)
    O->>UI: Desactiva Modo Avión (o acciona "Sincronizar ahora")
    UI->>Repo: syncPendingCheckins(eventId)
    Repo->>SQL: SELECT * FROM checkin_sync_queue WHERE sync_status='PENDING_SYNC'
    Repo->>API: POST /api/v1/events/{eventId}/checkins/sync (lote con operation_id y checked_in_at)
    rect rgb(230, 245, 255)
        Note over API,DB: Reconciliación idempotente en PostgreSQL
        API->>DB: INSERT checkin_sync_ops ON CONFLICT (operation_id) DO NOTHING
        API->>DB: UPDATE tickets SET status='USED', checked_in_at=COALESCE(checked_in_at, payload.checked_in_at)
    end
    API-->>Repo: HTTP 200 OK (appliedIds, alreadySyncedIds, syncedAt)
    Repo->>SQL: UPDATE checkin_sync_queue SET sync_status='SYNCED' + actualiza last_synced_at
    Repo-->>UI: Contadores Pendientes Sync = 0 · Confirmado por servidor
```

---

## 2.4 Mecanismos de resiliencia y garantías ante fallos (`P01`–`P10`, `D03`)

| Escenario de fallo | Mecanismo técnico en StampGo | Garantía observable |
| :--- | :--- | :--- |
| **Arranque en frío sin red (`P04`)** | `AuthRepository` lee JWT y metadatos locales desde `flutter_secure_storage` sin bloquearse esperando a `stampgo-api`. | Si el token no expiró, abre `S02` en menos de 2 s con acceso total a `S05` y `S06`; nunca invalida la sesión por un error de red (`RN-05`). |
| **Diferenciación red vs. servidor (`P03` vs. `P09`)** | Si `connectivity_plus == none` → `OFFLINE_NO_NETWORK`. Si hay Wi-Fi/datos pero `dio` recibe `ConnectionError`, `ConnectTimeout (4s)`, `ReceiveTimeout (8s)` o `HTTP 5xx` → `REMOTE_UNAVAILABLE`. | El banner superior distingue ambos fallos distribuidos y libera siempre los indicadores de carga (`RNF02`, `RNF06`). |
| **Corte a mitad de descarga de eventos o padrón (`RNF08`)** | Todas las escrituras de sincronización en `sqflite` ocurren dentro de `await db.transaction((txn) async { ... })` tras validar el JSON completo en memoria. | Cualquier corte deja intacta la instantánea local anterior y su `last_synced_at` real. |
| **Reintento duplicado de lote de check-ins (`RF-016`)** | Clave de idempotencia doble en servidor: tabla `checkin_sync_ops(operation_id PK)` y transición monotónica `ISSUED → USED` preservando el primer `checked_in_at`. | Reenviar el mismo lote `N` veces tras microcortes produce exactamente un ingreso por ticket y responde `HTTP 200`. |
| **Cambio de usuario en el mismo teléfono (`RF12`, `D03`)** | `logout()` verifica primero `COUNT(*) FROM checkin_sync_queue WHERE sync_status='PENDING_SYNC'` (advirtiendo si `> 0`) y ejecuta purga de Keystore + `DELETE` transaccional de tablas privadas en SQLite. | Cero fuga de tickets QR o padrones hacia el siguiente usuario que inicie sesión en el dispositivo. |

# 03. Modelo de Datos y Contratos de Interoperabilidad

> **Referencias:** [SRS/02-arquitectura-y-componentes.md](../SRS/02-arquitectura-y-componentes.md) · [SRS/03-requisitos-funcionales/README.md](../SRS/03-requisitos-funcionales/README.md) · [ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) · [ADR-003](../ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md) · [ADR-004](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md)

---

## 3.1 Modelo Entidad-Relación en PostgreSQL 16 (`stampgo-db`)

El backend FastAPI es propietario exclusivo de la instancia `stampgo-db`, gestionada mediante migraciones Alembic versionadas:

```mermaid
erDiagram
    USERS ||--o{ EVENTS : "crea como organizador"
    USERS ||--o{ TICKETS : "adquiere como asistente"
    USERS ||--o{ SIMULATED_PAYMENTS : "ejecuta prueba"
    EVENTS ||--o{ TICKETS : "emite hasta cutoff_at"
    EVENTS ||--o{ SIMULATED_PAYMENTS : "registra intentos"
    SIMULATED_PAYMENTS |o--o| TICKETS : "origina si APPROVED"
    TICKETS ||--o{ CHECKIN_SYNC_OPS : "reconcilia idempotente"

    USERS {
        uuid id PK
        string full_name
        string email UK
        string password_hash
        timestamptz created_at
    }

    EVENTS {
        uuid id PK
        uuid creator_id FK
        string title
        string description
        string location
        string modality
        int base_price_cents
        int capacity
        int issued_count
        timestamptz starts_at
        timestamptz original_cutoff_at
        timestamptz cutoff_at
        string status
        timestamptz created_at
        timestamptz updated_at
    }

    SIMULATED_PAYMENTS {
        uuid id PK
        uuid event_id FK
        uuid attendee_id FK
        int base_price_cents
        int fee_amount_cents
        int total_amount_cents
        string card_brand
        string card_last4_test
        string status
        string rejection_reason
        timestamptz created_at
    }

    TICKETS {
        uuid id PK
        uuid event_id FK
        uuid attendee_id FK
        uuid payment_id FK
        string qr_token UK
        string short_code
        string status
        timestamptz issued_at
        timestamptz checked_in_at
        timestamptz synced_at
    }

    CHECKIN_SYNC_OPS {
        uuid operation_id PK
        uuid event_id FK
        uuid ticket_id FK
        timestamptz checked_in_at
        timestamptz received_at
    }
```

### Restricciones de integridad declarativas en PostgreSQL

- **`events`:** `CHECK (modality IN ('FREE', 'PAID'))`, `CHECK ((modality = 'FREE' AND base_price_cents = 0) OR (modality = 'PAID' AND base_price_cents >= 50))`, `CHECK (capacity >= 1 AND issued_count >= 0 AND issued_count <= capacity)`, `CHECK (cutoff_at <= starts_at)` y `CHECK (ABS(EXTRACT(EPOCH FROM (cutoff_at - original_cutoff_at))) <= 86400)`.
- **`tickets`:** `UNIQUE (event_id, attendee_id)` (`RN-14`: un ticket máximo por asistente y evento en v1.0), `UNIQUE (qr_token)` y `CHECK (status IN ('ISSUED', 'USED'))`.
- **`simulated_payments`:** `CHECK (fee_amount_cents = ((base_price_cents * 8 + 50) / 100))` y `CHECK (total_amount_cents = base_price_cents + fee_amount_cents)`; cero columnas para PAN completo o CVV (`RN-17`).
- **`checkin_sync_ops`:** `operation_id` como clave primaria garantizando deduplicación exacta de lotes reenviados (`RF-016`).

---

## 3.2 Modelo de Persistencia Local en el Dispositivo (`SQLite` + `Keystore`)

### Esquema relacional en SQLite (`sqflite` · `stampgo_local.db`)

```mermaid
erDiagram
    CACHED_EVENTS ||--o{ CLOSED_ROSTER_ENTRIES : "padrón post-corte"
    CLOSED_ROSTER_ENTRIES ||--o| CHECKIN_SYNC_QUEUE : "encola ingreso"

    CACHED_EVENTS {
        text id PK
        text creator_id
        text title
        text description
        text location
        text modality
        int base_price_cents
        int fee_amount_cents
        int total_amount_cents
        int capacity
        int issued_count
        text starts_at
        text original_cutoff_at
        text cutoff_at
        text status
        text synced_at
    }

    MY_TICKETS {
        text ticket_id PK
        text user_id
        text event_id
        text event_title
        text event_location
        text event_starts_at
        text qr_token
        text qr_payload_json
        text short_code
        text status
        int total_paid_cents
        text issued_at
        text checked_in_at
        text sync_origin
    }

    CLOSED_ROSTER_ENTRIES {
        text ticket_id PK
        text event_id
        text qr_token
        text short_code
        text attendee_name
        text attendee_email
        text status
        text checked_in_at
        text sync_state
    }

    CHECKIN_SYNC_QUEUE {
        text operation_id PK
        text event_id
        text ticket_id
        text qr_token
        text checked_in_at
        text sync_status
        int attempt_count
        text last_error
    }

    SYNC_METADATA {
        text resource_key PK
        text last_synced_at
    }
```

- **Índice crítico de puerta (`S06`):** `CREATE UNIQUE INDEX idx_roster_event_qr ON closed_roster_entries(event_id, qr_token);` garantiza validación e invalidación instantánea en modo avión incluso con miles de asistentes.
- **Claves cifradas en `flutter_secure_storage` (Android Keystore):** `auth.access_token`, `auth.user_id`, `auth.email`, `auth.full_name` y `auth.expires_at_utc`.

---

## 3.3 Contratos REST HTTP/JSON (`stampgo-api` · `/api/v1`)

Todas las fechas viajan en `ISO-8601 UTC` (`...Z`), los montos en centavos enteros y las rutas protegidas exigen cabecera `Authorization: Bearer <jwt>`.

| Método y Ruta | Auth / Rol | Códigos HTTP | Propósito y reglas clave |
| :--- | :--- | :--- | :--- |
| `GET /api/v1/health` | Público | `200` | Sonda liviana de disponibilidad real del backend (`P09`, `P10`). |
| `POST /api/v1/auth/register` | Público | `201`, `409`, `422` | Registra usuario con `bcrypt` y devuelve perfil + JWT (`RF-003`). |
| `POST /api/v1/auth/login` | Público | `200`, `401`, `422` | Valida credenciales y emite JWT con `expiresAt` (`RF-003`). |
| `POST /api/v1/auth/logout` | Usuario | `204` | Notificación best-effort de cierre; la limpieza local ocurre siempre (`RF-005`). |
| `GET /api/v1/events` | Usuario | `200` | Lista eventos recalculando transición automática a `CUTOFF_CLOSED` si `now >= cutoff_at` (`RF-009`). |
| `POST /api/v1/events` | Organizador | `201`, `422` | Crea evento `FREE` o `PAID` fijando `original_cutoff_at = cutoff_at` (`RF-006`). |
| `GET /api/v1/events/{event_id}` | Usuario | `200`, `404` | Detalle completo de un evento, cupos restantes y desglose `+8%` (`RF-009`). |
| `PATCH /api/v1/events/{event_id}/cutoff` | Creador | `200`, `403`, `409`, `422` | Ajusta `cutoff_at` validando `\|delta\| <= 24h`, `<= starts_at` y cero check-ins previos (`RF-007`). |
| `GET /api/v1/events/{event_id}/roster` | Creador | `200`, `403`, `409` | Si `now >= cutoff_at`, cierra lista y entrega el padrón completo con `qrToken` para puerta offline (`RF-008`). |
| `POST /api/v1/events/{event_id}/tickets/free` | Asistente | `201`, `409`, `422` | Emite ticket directo con `qrToken` de 256 bits en evento `FREE` abierto (`RF-010`). |
| `POST /api/v1/events/{event_id}/tickets/purchase` | Asistente | `201`, `402`, `409`, `422` | Evalúa tarjeta de prueba con comisión del `8%`; solo emite ticket si `APPROVED` (`RF-011`, `D02`). |
| `GET /api/v1/tickets/me` | Asistente | `200` | Retorna todos los tickets confirmados del usuario autenticado (`RF-012`). |
| `POST /api/v1/events/{event_id}/checkins/sync` | Creador | `200`, `403`, `422` | Reconcilia de forma idempotente el lote de ingresos capturados en `S06` (`RF-016`, `P07`). |

### Ejemplo 1 · Compra simulada con comisión del `8%` (`POST /api/v1/events/{event_id}/tickets/purchase`)

**Solicitud:**
```json
{
  "testCardNumber": "4111111111111111",
  "testCardHolder": "PAULO DEMO",
  "testExpiry": "12/28",
  "testCvv": "123",
  "expectedTotalCents": 2700
}
```

**Respuesta exitosa (`HTTP 201 Created`):**
```json
{
  "payment": {
    "paymentId": "8b6e7d4a-3f11-4d91-9a21-6c4e08f12c90",
    "status": "APPROVED",
    "basePriceCents": 2500,
    "feeAmountCents": 200,
    "totalAmountCents": 2700,
    "cardBrand": "VISA_TEST",
    "cardLast4Test": "1111"
  },
  "ticket": {
    "ticketId": "52c81c74-9c1a-4b4e-8f12-2d93d7a114ef",
    "eventId": "19f3e2a1-7b20-4c9a-90b5-8f31a2c44d10",
    "shortCode": "STG-7A114E",
    "status": "ISSUED",
    "issuedAt": "2026-12-15T19:22:10Z",
    "qrPayload": {
      "v": 1,
      "eventId": "19f3e2a1-7b20-4c9a-90b5-8f31a2c44d10",
      "ticketId": "52c81c74-9c1a-4b4e-8f12-2d93d7a114ef",
      "qrToken": "x9K2mP7vQ4nL8rT1wZ5cB3fH6jN0sD4gV8yA2eU6iO0"
    }
  }
}
```

### Ejemplo 2 · Sincronización idempotente de check-ins (`POST /api/v1/events/{event_id}/checkins/sync`)

**Solicitud:**
```json
{
  "clientSyncedAttemptAt": "2026-12-20T23:45:10Z",
  "records": [
    {
      "operationId": "d4c77f0e-41c8-4f3b-9e6a-0c8e72a15f99",
      "ticketId": "52c81c74-9c1a-4b4e-8f12-2d93d7a114ef",
      "qrToken": "x9K2mP7vQ4nL8rT1wZ5cB3fH6jN0sD4gV8yA2eU6iO0",
      "checkedInAt": "2026-12-20T21:14:03Z"
    }
  ]
}
```

**Respuesta (`HTTP 200 OK`):**
```json
{
  "eventId": "19f3e2a1-7b20-4c9a-90b5-8f31a2c44d10",
  "serverSyncedAt": "2026-12-20T23:45:11Z",
  "appliedOperationIds": ["d4c77f0e-41c8-4f3b-9e6a-0c8e72a15f99"],
  "alreadyProcessedOperationIds": [],
  "rejectedRecords": []
}
```

### Ejemplo 3 · Contrato estándar de error de validación (`HTTP 422 Unprocessable Entity`)

FastAPI normaliza los errores de Pydantic v2 mediante un `exception_handler` dedicado para cumplir el contrato de la skill `data-validation`:

```json
{
  "code": "VALIDATION_ERROR",
  "message": "Uno o más campos no cumplen las reglas del contrato.",
  "errors": {
    "cutoffAt": [
      "La fecha de corte no puede desplazarse más de 24 horas respecto a la fecha original."
    ]
  }
}
```

---

## 3.4 Perfiles deterministas de tarjetas de prueba (`RN-17`, `D02`)

Para impedir el ingreso accidental de tarjetas bancarias reales y permitir pruebas deterministas en `D02`:

| Número simbólico de prueba | Marca reportada | Resultado en `stampgo-api` | Código HTTP y efecto |
| :--- | :--- | :--- | :--- |
| `4111111111111111` | `VISA_TEST` | `APPROVED` | `201 Created` · Registra pago `+8%` y emite ticket con `qrToken`. |
| `5555555555554444` | `MASTERCARD_TEST` | `APPROVED` | `201 Created` · Registra pago `+8%` y emite ticket con `qrToken`. |
| `4000000000000002` | `VISA_TEST` | `DECLINED` (`INSUFFICIENT_FUNDS_SIMULATED`) | `402 Payment Required` · Sin ticket y cupo intacto. |
| `4000000000000069` | `VISA_TEST` | `DECLINED` (`EXPIRED_CARD_SIMULATED`) | `402 Payment Required` · Sin ticket y cupo intacto. |
| Cualquier otro número | — | Rechazo de validación | `422 Unprocessable Entity` · Rechaza números no pertenecientes al catálogo de prueba (`RN-17`). |

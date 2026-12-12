# 03. Requisitos Funcionales y Contratos Lógicos

> **Fuentes:** [CONTEXTO.md](../../../CONTEXTO.md) · [INDICACIONES-RETO/parte1.md](../../../INDICACIONES-RETO/parte1.md) · **Índice SRS:** [SRS/README.md](../README.md) · **Relacionado:** [02-arquitectura-y-componentes.md](../02-arquitectura-y-componentes.md) · [05-plan-de-pruebas.md](../05-plan-de-pruebas.md) · [SAD/03-datos-y-contratos.md](../../SAD/03-datos-y-contratos.md)

Este módulo organiza los dieciséis requisitos funcionales atómicos de **StampGo** (`RF-001` a `RF-016`) en **cuatro bloques cohesivos (`B1`–`B4`)**, junto con su matriz de cobertura frente a los requisitos obligatorios del reto (`RF01`–`RF12`), el mapa de pantallas (`S01`–`S06`) y los contratos lógicos de comunicación.

---

## Índice de bloques funcionales (`B1`–`B4`)

| Bloque | Archivo | Rango RF | Alcance funcional |
| :--- | :--- | :--- | :--- |
| **B1** | [B1-base-movil-y-sesion.md](./B1-base-movil-y-sesion.md) | `RF-001` a `RF-005` | Instalación APK autónoma, navegación entre pantallas, registro/login, arranque en frío offline y cierre de sesión con purga local. |
| **B2** | [B2-gestion-eventos-y-padron.md](./B2-gestion-eventos-y-padron.md) | `RF-006` a `RF-008` | Creación de eventos gratuitos/pagados, ajuste de fecha de corte (`±24 h`) y descarga persistente del padrón cerrado (Organizador). |
| **B3** | [B3-catalogo-pagos-y-tickets-qr.md](./B3-catalogo-pagos-y-tickets-qr.md) | `RF-009` a `RF-012` | Consulta online/offline del catálogo, ticket gratuito, pago simulado con comisión del `8%` y visor de código QR sin conexión (Asistente). |
| **B4** | [B4-checkin-offline-resiliencia-y-sync.md](./B4-checkin-offline-resiliencia-y-sync.md) | `RF-013` a `RF-016` | Escaneo/invalidación QR en puerta sin red, estado de conectividad y última actualización, degradación controlada y sincronización idempotente. |

---

## 3.1 Matriz de cobertura general (Reto `RF01`–`RF12` ↔ Dominio `RF-001`–`RF-016`)

| ID Reto | Requisito obligatorio del reto | Requisitos atómicos en StampGo | Bloque |
| :--- | :--- | :--- | :--- |
| **RF01** | Aplicación móvil instalable (APK Android autónoma) | `RF-001` | [B1](./B1-base-movil-y-sesion.md) |
| **RF02** | Navegación funcional (mínimo 5 pantallas coherentes) | `RF-002` (6 pantallas conectadas) | [B1](./B1-base-movil-y-sesion.md) |
| **RF03** | Autenticación integrada con backend y gestión de sesión | `RF-003` | [B1](./B1-base-movil-y-sesion.md) |
| **RF04** | Integración remota real (consultas y modificaciones) | `RF-006`, `RF-007`, `RF-008`, `RF-009`, `RF-010`, `RF-011`, `RF-016` | [B2](./B2-gestion-eventos-y-padron.md), [B3](./B3-catalogo-pagos-y-tickets-qr.md), [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF05** | Persistencia local tras cierre y reinicio | `RF-008`, `RF-009`, `RF-010`, `RF-011`, `RF-012`, `RF-013` | [B2](./B2-gestion-eventos-y-padron.md), [B3](./B3-catalogo-pagos-y-tickets-qr.md), [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF06** | Inicio sin conexión respetando políticas de sesión | `RF-004` | [B1](./B1-base-movil-y-sesion.md) |
| **RF07** | Consulta y navegación offline de listados y detalles | `RF-009`, `RF-012`, `RF-013` | [B3](./B3-catalogo-pagos-y-tickets-qr.md), [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF08** | Estado de conectividad e indisponibilidad remota | `RF-014` | [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF09** | Actualización de información al restablecer conexión | `RF-016` | [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF10** | Visualización de fecha y hora de última actualización | `RF-014`, `RF-016` | [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF11** | Degradación controlada sin confirmar éxitos inexistentes | `RF-015` (aplicado en `RF-003`, `RF-006`, `RF-007`, `RF-008`, `RF-010`, `RF-011`) | [B4](./B4-checkin-offline-resiliencia-y-sync.md) |
| **RF12** | Cierre de sesión e invalidación/aislamiento local | `RF-005` | [B1](./B1-base-movil-y-sesion.md) |

---

## 3.2 Mapa de pantallas funcionales mínimas (`RF02`)

El sistema supera el mínimo exigido de cinco pantallas mediante seis vistas funcionales interconectadas:

| Código | Pantalla | Actor principal | Modo Offline | Requisitos asociados |
| :--- | :--- | :--- | :--- | :--- |
| **S01** | **Acceso y Registro de Cuenta** | Usuario no autenticado | Solo validación local informativa; exige red para autenticar por primera vez | `RF-002`, `RF-003`, `RF-015` |
| **S02** | **Explorar Eventos y Mis Eventos Creados** | Asistente / Organizador | Lectura completa de instantánea persistida + banner red + `lastSyncedAt` | `RF-002`, `RF-009`, `RF-014`, `RF-016` |
| **S03** | **Crear y Administrar Evento (Corte y Padrón)** | Organizador (creador) | Consulta de padrón descargado offline; creación, ajuste de corte y descarga inicial exigen servidor | `RF-006`, `RF-007`, `RF-008`, `RF-015` |
| **S04** | **Detalle de Evento y Obtención / Pago Simulado (8%)** | Asistente | Consulta de detalle cacheado offline; reserva gratuita y pago simulado exigen confirmación remota | `RF-009`, `RF-010`, `RF-011`, `RF-015` |
| **S05** | **Mis Tickets y Visor de Código QR** | Asistente | **100% operativo sin conexión** sobre tickets emitidos y guardados localmente | `RF-004`, `RF-012` |
| **S06** | **Escáner y Control de Check-in en Puerta** | Organizador (creador) | **100% operativo sin conexión** contra padrón local descargado + cola de sincronización | `RF-013`, `RF-014`, `RF-016` |

---

## 3.3 Contratos lógicos de comunicación y modelos de dominio

Estos contratos definen las operaciones e invariantes lógicas de intercambio entre el cliente móvil y el servicio remoto (`RNF03`). La especificación física detallada de esquemas PostgreSQL/SQLite y rutas HTTP/JSON de FastAPI se encuentra en [SAD/03-datos-y-contratos.md](../../SAD/03-datos-y-contratos.md).

### Operaciones remotas principales

| Operación lógica | Método / Semántica | Actor | Efecto en servidor | Política ante falta de servidor |
| :--- | :--- | :--- | :--- | :--- |
| `Auth.Register` / `Auth.Login` | Escritura / Lectura autenticada | Usuario | Crea cuenta o valida credenciales; emite token de sesión. | Bloqueada con degradación controlada (`RF-015`). |
| `Auth.Logout` | Escritura | Usuario autenticado | Revoca token remoto (best-effort); el borrado local ocurre siempre (`RF-005`). | Limpieza local inmediata aunque falle la red. |
| `Events.List` / `Events.GetDetail` | Consulta | Usuario autenticado | Retorna catálogo y detalle con `cutoffAt`, precio, comisión 8% y estado (`OPEN` / `CUTOFF_CLOSED`). | Fallback transparente a `local-store` + `lastSyncedAt` (`RF-009`). |
| `Events.Create` | Escritura | Organizador | Crea evento gratuito o pagado con `originalCutoffAt = cutoffAt`. | Bloqueada con degradación controlada (`RF-015`). |
| `Events.UpdateCutoff` | Escritura | Organizador creador | Actualiza `cutoffAt` validando `\|newCutoff - originalCutoff\| <= 24h` y `<= startsAt`. | Bloqueada con degradación controlada (`RF-015`). |
| `Events.DownloadClosedRoster` | Consulta protegida | Organizador creador | Si `now >= cutoffAt`, cierra inscripción y entrega el padrón completo de tickets y `qrToken`. | Descarga inicial bloqueada offline; padrón ya descargado se lee desde disco (`RF-008`). |
| `Tickets.IssueFree` | Escritura transaccional | Asistente | Verifica `OPEN` y cupo; emite ticket gratuito con `qrToken` único. | Bloqueada con degradación controlada (`RF-015`). |
| `Tickets.PurchaseSimulated` | Escritura transaccional | Asistente | Calcula comisión `8%`, evalúa tarjeta de prueba simbólica (`APPROVED`/`DECLINED`) y emite ticket solo si aprueba. | Bloqueada con degradación controlada (`RF-015`). |
| `Tickets.ListMine` | Consulta | Asistente | Retorna tickets confirmados pertenecientes al usuario autenticado. | Lectura y renderizado QR 100% desde `local-store` (`RF-012`). |
| `Checkins.SyncBatch` | Escritura idempotente | Organizador creador | Registra en bloque los tickets escaneados (`ISSUED → USED`) preservando `checkedInAt`. | Permanece en cola persistente `PENDING_SYNC` hasta reconectar (`RF-016`). |
| `Health.Ping` | Consulta liviana | Sistema móvil | Confirma disponibilidad operativa real de `remote-api` (`P09`/`P10`). | Clasifica estado como `REMOTE_UNAVAILABLE` (`RF-014`). |

### Estructura lógica del payload QR del ticket

Cada código QR representa un objeto compacto verificable contra el padrón local sin llamadas de red:

```json
{
  "v": 1,
  "eventId": "evt_01J...",
  "ticketId": "tkt_01J...",
  "qrToken": "32-bytes-high-entropy-opaque-secret-encoded"
}
```

- **Propiedad de no adivinabilidad (`CONTEXTO.md`):** `qrToken` debe generarse en el servidor con al menos **128 a 256 bits de entropía criptográfica** (nunca identificadores secuenciales `1, 2, 3` ni datos predecibles del correo del asistente), evitando que alguien fabrique un QR válido sin estar en el padrón descargado.

### Contrato lógico de sincronización de check-ins (`Checkins.SyncBatch`)

```json
{
  "eventId": "evt_01J...",
  "clientSyncedAttemptAt": "2026-12-20T23:45:10Z",
  "records": [
    {
      "operationId": "op_uuid_v4",
      "ticketId": "tkt_01J...",
      "qrToken": "32-bytes-high-entropy-opaque-secret-encoded",
      "checkedInAt": "2026-12-20T21:14:03Z"
    }
  ]
}
```

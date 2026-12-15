# 03. Catálogo de Issues para GitHub (`STG-01`–`STG-20`)

> **Referencias:** [README.md](./README.md) · [01-matriz-raci.md](./01-matriz-raci.md) · [02-matriz-trazabilidad.md](./02-matriz-trazabilidad.md) · [SRS](../SRS/README.md) · [SAD](../SAD/README.md)

Este documento centraliza la especificación de los **20 issues** correspondientes a las épicas `EP-01`–`EP-05`, listos para su seguimiento en GitHub (`carlosfernandev/Stamp-Go`). Cada issue mantiene trazabilidad directa hacia el SRS, SAD/ADR, pruebas (`P01`–`P10`, `D01`–`D03`) y su responsable único (`A`) definido en la matriz RACI.

---

## Índice de Issues publicados (`STG-01`–`STG-20`)

| Ticket | Épica / Etiqueta | Título del Issue | Responsable (`A`) | Issue GitHub |
| :--- | :--- | :--- | :--- | :--- |
| **`STG-01`** | `EP-01-infra` | `[STG-01] Configurar docker-compose.yml (stampgo-net) y .env.example` | Carlos | [#1](https://github.com/carlosfernandev/Stamp-Go/issues/1) |
| **`STG-02`** | `EP-01-infra` | `[STG-02] Implementar modelos SQLAlchemy 2.0 y migraciones Alembic` | Carlos | [#2](https://github.com/carlosfernandev/Stamp-Go/issues/2) |
| **`STG-03`** | `EP-01-infra` | `[STG-03] Configurar núcleo FastAPI (JWT/bcrypt, HTTP 422 y /health)` | Paulo | [#3](https://github.com/carlosfernandev/Stamp-Go/issues/3) |
| **`STG-04`** | `EP-02-backend` | `[STG-04] Implementar endpoints /api/v1/auth/* y pruebas pytest` | Paulo | [#4](https://github.com/carlosfernandev/Stamp-Go/issues/4) |
| **`STG-05`** | `EP-02-backend` | `[STG-05] Implementar CRUD de eventos, ajuste de corte ±24 h y /roster` | Carlos | [#5](https://github.com/carlosfernandev/Stamp-Go/issues/5) |
| **`STG-06`** | `EP-02-backend` | `[STG-06] Implementar emisión gratuita, pago simulado +8% y qr_token 256-bit` | Paulo | [#6](https://github.com/carlosfernandev/Stamp-Go/issues/6) |
| **`STG-07`** | `EP-02-backend` | `[STG-07] Implementar POST /api/v1/events/{id}/checkins/sync idempotente` | Angel | [#7](https://github.com/carlosfernandev/Stamp-Go/issues/7) |
| **`STG-08`** | `EP-03-mobile-core` | `[STG-08] Inicializar proyecto Flutter 3 en 4 capas (go_router, dio, tokens)` | Carlos | [#8](https://github.com/carlosfernandev/Stamp-Go/issues/8) |
| **`STG-09`** | `EP-03-mobile-core` | `[STG-09] Implementar sqflite (stampgo_local.db) y flutter_secure_storage` | Angel | [#9](https://github.com/carlosfernandev/Stamp-Go/issues/9) |
| **`STG-10`** | `EP-03-mobile-core` | `[STG-10] Implementar ConnectivityProbe dual, banner global y lastSyncedAt` | Angel | [#10](https://github.com/carlosfernandev/Stamp-Go/issues/10) |
| **`STG-11`** | `EP-03-mobile-core` | `[STG-11] Implementar S01 (Auth/Registro, RF-015 y arranque en frío offline)` | Paulo | [#11](https://github.com/carlosfernandev/Stamp-Go/issues/11) |
| **`STG-12`** | `EP-04-mobile-flows` | `[STG-12] Implementar S02 (Eventos) y S03 (Crear/Corte/Padrón)` | Carlos | [#12](https://github.com/carlosfernandev/Stamp-Go/issues/12) |
| **`STG-13`** | `EP-04-mobile-flows` | `[STG-13] Implementar S04 (Detalle, cálculo 8%, tarjeta prueba y bloqueo offline)` | Paulo | [#13](https://github.com/carlosfernandev/Stamp-Go/issues/13) |
| **`STG-14`** | `EP-04-mobile-flows` | `[STG-14] Implementar S05 (Mis Tickets y Visor QR qr_flutter 100% offline)` | Angel | [#14](https://github.com/carlosfernandev/Stamp-Go/issues/14) |
| **`STG-15`** | `EP-04-mobile-flows` | `[STG-15] Implementar S06 (Escáner mobile_scanner offline, D01 y sync)` | Angel | [#15](https://github.com/carlosfernandev/Stamp-Go/issues/15) |
| **`STG-16`** | `EP-05-qa-entrega` | `[STG-16] Compilar stampgo.apk standalone y validar instalación física (P01)` | Carlos | [#16](https://github.com/carlosfernandev/Stamp-Go/issues/16) |
| **`STG-17`** | `EP-05-qa-entrega` | `[STG-17] Ejecutar y documentar evidencias P01–P06 y D03` | Paulo | [#17](https://github.com/carlosfernandev/Stamp-Go/issues/17) |
| **`STG-18`** | `EP-05-qa-entrega` | `[STG-18] Ejecutar y documentar evidencias P07–P10, D01 y D02` | Angel | [#18](https://github.com/carlosfernandev/Stamp-Go/issues/18) |
| **`STG-19`** | `EP-05-qa-entrega` | `[STG-19] Redactar README.md (14 puntos) y publicar Release v1.0.0 con APK` | Carlos | [#19](https://github.com/carlosfernandev/Stamp-Go/issues/19) |
| **`STG-20`** | `EP-05-qa-entrega` | `[STG-20] Grabar video (5–8 min, 3 voces) y generar PDF único de entrega` | Carlos | [#20](https://github.com/carlosfernandev/Stamp-Go/issues/20) |

---

## Especificación detallada por Issue

### `STG-01` · Configurar `docker-compose.yml` (`stampgo-net`) y `.env.example`
- **Épica:** `EP-01` · **Responsable (`A`):** Carlos · **Requisitos:** `RNF03`, `RNF07` · **Pruebas:** `P02`, `P09`, `P10`
- **Referencias:** `docs/SAD/04-despliegue-observabilidad-y-seguridad.md`, `docs/ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md`
- **Tareas:**
  - Crear `docker-compose.yml` con servicios `stampgo-db` (`postgres:16-alpine` con `healthcheck`), `stampgo-api` y perfil opcional `--profile build` (`flutter-apk-builder`) en la red `stampgo-net`.
  - Crear `.env.example` documentado sin contraseñas ni tokens reales.
- **Definition of Done:** `docker compose up -d` levanta PostgreSQL y FastAPI por DNS interno (`stampgo-db:5432`) sin IPs fijas ni secretos expuestos.

### `STG-02` · Implementar modelos SQLAlchemy 2.0 y migraciones Alembic
- **Épica:** `EP-01` · **Responsable (`A`):** Carlos · **Requisitos:** `RF04`, `RNF08` · **Pruebas:** `P02`, `P07`, `D02`
- **Referencias:** `docs/SAD/03-datos-y-contratos.md`, `docs/ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md`
- **Tareas:**
  - Definir modelos `users`, `events`, `simulated_payments`, `tickets` y `checkin_sync_ops` con `CHECK` y `UNIQUE` (`(event_id, attendee_id)`, `qr_token`, `operation_id`).
  - Configurar Alembic y generar migración inicial verificable con `alembic upgrade head`.
- **Definition of Done:** Migración limpia en PostgreSQL 16 sin columnas para PAN/CVV reales (`RN-17`).

### `STG-03` · Configurar núcleo FastAPI (`JWT/bcrypt`, `HTTP 422` y `/health`)
- **Épica:** `EP-01` · **Responsable (`A`):** Paulo · **Requisitos:** `RNF02`, `RNF03`, `RNF07`, `RNF10` · **Pruebas:** `P02`, `P09`, `P10`
- **Referencias:** `docs/SAD/01-vision-y-vistas-c4.md`, `docs/SAD/03-datos-y-contratos.md`, `.agents/skills/data-validation/SKILL.md`
- **Tareas:**
  - Configurar `backend/app/core/` (`config.py`, `security.py` con `bcrypt` y JWT `HS256`, logging JSON sanitizado sin secretos).
  - Registrar `exception_handler` global normalizando errores Pydantic a `{ code: "VALIDATION_ERROR", message, errors }` (`HTTP 422`) y endpoint `GET /api/v1/health`.
- **Definition of Done:** `GET /api/v1/health` responde `200` y las respuestas `422` cumplen el contrato estándar.

### `STG-04` · Implementar endpoints `/api/v1/auth/*` y pruebas `pytest`
- **Épica:** `EP-02` · **Responsable (`A`):** Paulo · **Requisitos:** `RF03`, `RF12`, `RF-003`, `RF-005` · **Pruebas:** `P02`, `D03`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B1-base-movil-y-sesion.md`, `docs/SAD/03-datos-y-contratos.md`
- **Tareas:**
  - Implementar `POST /api/v1/auth/register`, `POST /api/v1/auth/login` y `POST /api/v1/auth/logout`.
  - Escribir pruebas `pytest` cubriendo `201`, `200`, `401`, `409` (correo duplicado) y `422`.
- **Definition of Done:** Flujo de autenticación real verificado con `pytest` pasando al 100%.

### `STG-05` · Implementar CRUD de eventos, ajuste de corte `±24 h` y `/roster`
- **Épica:** `EP-02` · **Responsable (`A`):** Carlos · **Requisitos:** `RF04`, `RF-006`–`RF-009` · **Pruebas:** `P02`, `P08`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B2-gestion-eventos-y-padron.md`, `docs/SAD/03-datos-y-contratos.md`
- **Tareas:**
  - Implementar `GET /api/v1/events`, `POST /api/v1/events`, `GET /api/v1/events/{id}`, `PATCH /api/v1/events/{id}/cutoff` y `GET /api/v1/events/{id}/roster`.
  - Validar propiedad del creador (`403`), margen `±24 h` (`422`), transición `CUTOFF_CLOSED` y bloqueo si existen check-ins previos.
- **Definition of Done:** Pruebas `pytest` cubriendo creación `FREE`/`PAID`, ajuste de corte fuera de rango y entrega de padrón post-corte.

### `STG-06` · Implementar emisión gratuita, pago simulado `+8%` y `qr_token` 256-bit
- **Épica:** `EP-02` · **Responsable (`A`):** Paulo · **Requisitos:** `RF04`, `RF-010`, `RF-011`, `RNF07` · **Pruebas:** `P02`, `D02`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B3-catalogo-pagos-y-tickets-qr.md`, `docs/ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md`
- **Tareas:**
  - Implementar `POST /api/v1/events/{id}/tickets/free`, `POST /api/v1/events/{id}/tickets/purchase` y `GET /api/v1/tickets/me`.
  - Calcular `fee_amount_cents = (base * 8 + 50) // 100`, evaluar perfiles deterministas de tarjetas de prueba (`402` sin mutar cupo en rechazo, `422` en tarjetas no autorizadas) y generar `qr_token` CSPRNG con `secrets.token_urlsafe(32)`.
- **Definition of Done:** Pruebas `pytest` verificando cálculo entero `8%`, unicidad `(event_id, attendee_id)` y bloqueo transaccional de cupos (`SELECT FOR UPDATE`).

### `STG-07` · Implementar `POST /api/v1/events/{id}/checkins/sync` idempotente
- **Épica:** `EP-02` · **Responsable (`A`):** Angel · **Requisitos:** `RF09`, `RF-016`, `RNF08` · **Pruebas:** `P07`, `P10`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B4-checkin-offline-resiliencia-y-sync.md`, `docs/SAD/02-flujos-offline-y-resiliencia.md`
- **Tareas:**
  - Validar creador del evento (`403`), procesar lote en transacción ACID usando `checkin_sync_ops(operation_id)` (`ON CONFLICT DO NOTHING`) y actualizar `tickets.status = 'USED'` preservando el primer `checked_in_at`.
  - Escribir pruebas `pytest` de reenvío duplicado de lotes.
- **Definition of Done:** Reenviar el mismo lote 2 veces retorna `200` (`alreadyProcessedOperationIds`) sin duplicar ni alterar el timestamp original.

### `STG-08` · Inicializar proyecto Flutter 3 en 4 capas (`go_router`, `dio`, tokens)
- **Épica:** `EP-03` · **Responsable (`A`):** Carlos · **Requisitos:** `RF02`, `RNF04`, `RNF05`, `RNF06` · **Pruebas:** `P01`, `P04`
- **Referencias:** `docs/ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md`, `.agents/skills/mobile-offline-architecture/SKILL.md`, `.agents/skills/mobile-ui-design/SKILL.md`
- **Tareas:**
  - Crear `mobile/` con estructura `features/{auth,events,tickets,checkin}/{presentation,domain,data}` y `shared/ui/` con tokens ciruela/hielo (`#2F0C24`, `#592046`, `#BFC6CF`, `#E9EDF2`, `#FFFFFF`).
  - Configurar `go_router` (`S01`–`S06`), `dio` (`connectTimeout: 4s`, `receiveTimeout: 8s`) e inyección `--dart-define=API_BASE_URL`.
- **Definition of Done:** Cero imports de `dio` o `sqflite` en `presentation/` y `flutter analyze` sin errores.

### `STG-09` · Implementar `sqflite` (`stampgo_local.db`) y `flutter_secure_storage`
- **Épica:** `EP-03` · **Responsable (`A`):** Angel · **Requisitos:** `RF05`, `RF06`, `RF12`, `RNF07`, `RNF08` · **Pruebas:** `P04`, `P05`, `D03`
- **Referencias:** `docs/ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md`, `docs/SAD/03-datos-y-contratos.md`
- **Tareas:**
  - Crear migraciones SQLite (`cached_events`, `my_tickets`, `closed_roster_entries`, `checkin_sync_queue`, `sync_metadata`) e índice único `idx_roster_event_qr`.
  - Implementar `SecureSessionDataSource` en Android Keystore y purga transaccional de tablas privadas en `logout` con advertencia previa si `PENDING_SYNC > 0`.
- **Definition of Done:** Pruebas unitarias en Flutter verificando rollback ante error de descarga y limpieza multiusuario en `logout` (`D03`).

### `STG-10` · Implementar `ConnectivityProbe` dual, banner global y `lastSyncedAt`
- **Épica:** `EP-03` · **Responsable (`A`):** Angel · **Requisitos:** `RF08`, `RF10`, `RF-014`, `RNF02` · **Pruebas:** `P03`, `P09`, `P10`
- **Referencias:** `docs/SAD/02-flujos-offline-y-resiliencia.md`, `.agents/skills/mobile-ui-design/SKILL.md`
- **Tareas:**
  - Combinar `connectivity_plus` + sonda `GET /api/v1/health` (`<= 4s`) para emitir `ONLINE`, `OFFLINE_NO_NETWORK` y `REMOTE_UNAVAILABLE`.
  - Implementar `ConnectivityBanner` y `LastSyncBadge` visibles en `S02`–`S06` con ícono + texto WCAG AA.
- **Definition of Done:** Widget tests comprobando transición visual diferenciada entre modo avión (`P03`) y backend caído (`P09`).

### `STG-11` · Implementar `S01` (Auth/Registro, `RF-015` y arranque en frío offline)
- **Épica:** `EP-03` · **Responsable (`A`):** Paulo · **Requisitos:** `RF03`, `RF06`, `RF11`, `RF-003`, `RF-004` · **Pruebas:** `P02`, `P04`, `P06`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B1-base-movil-y-sesion.md`, `docs/prototipo/index.html`
- **Tareas:**
  - Implementar UI y validación en línea de `S01` (Login/Registro) con botones `>= 48dp` y mapeo de errores `422`/`401`/`409`.
  - Bloquear login/registro inicial offline (`RF-015`) y restaurar sesión vigente desde Keystore en arranque frío sin red (`P04`).
- **Definition of Done:** `flutter test` cubriendo login, bloqueo offline y restauración offline de sesión vigente.

### `STG-12` · Implementar `S02` (Eventos) y `S03` (Crear/Corte/Padrón)
- **Épica:** `EP-04` · **Responsable (`A`):** Carlos · **Requisitos:** `RF04`, `RF07`, `RF-006`–`RF-009` · **Pruebas:** `P02`, `P05`, `P08`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B2-gestion-eventos-y-padron.md`, `docs/prototipo/index.html`
- **Tareas:**
  - Implementar `S02` (`Explorar` / `Organizados por mí`, buscador, pull-to-refresh, lectura caché offline) y `S03` (crear evento con checkbox *Evento gratuito*, `datetime-local`, ajuste corte `±24 h` y descarga de padrón cerrado).
  - Aplicar degradación controlada (`RF-015`) al crear/editar/descargar sin servidor.
- **Definition of Done:** Navegación offline en `S02` con `lastSyncedAt` y descarga transaccional de padrón en `S03` verificadas.

### `STG-13` · Implementar `S04` (Detalle, cálculo `8%`, tarjeta prueba y bloqueo offline)
- **Épica:** `EP-04` · **Responsable (`A`):** Paulo · **Requisitos:** `RF04`, `RF11`, `RF-010`, `RF-011`, `RF-015` · **Pruebas:** `P02`, `P06`, `D02`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B3-catalogo-pagos-y-tickets-qr.md`, `.agents/skills/data-validation/SKILL.md`
- **Tareas:**
  - Mostrar detalle cacheado del evento, desglose entero `Base + Comisión 8% = Total`, aviso *"Entorno de pago simulado — No ingresar tarjetas reales"* y perfiles de tarjetas de prueba.
  - Bloquear emisión gratuita o pago simulado sin servidor (`RF-015`, cero QR falsos).
- **Definition of Done:** Pruebas verificando rechazo `402` (`DECLINED`), aprobación `201` con persistencia en `my_tickets` y bloqueo offline (`P06`).

### `STG-14` · Implementar `S05` (Mis Tickets y Visor QR `qr_flutter` 100% offline)
- **Épica:** `EP-04` · **Responsable (`A`):** Angel · **Requisitos:** `RF05`, `RF07`, `RF-012`, `RNF01`, `RNF05` · **Pruebas:** `P04`, `P05`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B3-catalogo-pagos-y-tickets-qr.md`, `.agents/skills/mobile-ui-design/SKILL.md`
- **Tareas:**
  - Listar tickets persistidos en `my_tickets` y renderizar `qr_flutter` con payload JSON `v: 1` sobre contenedor `surface-qr-safe` (`#FFFFFF`, `quiet zone >= 4` módulos) y código corto legible.
- **Definition of Done:** Visor QR 100% funcional en modo avión incluso con tema oscuro del sistema operativo.

### `STG-15` · Implementar `S06` (Escáner `mobile_scanner` offline, `D01` y sync `PENDING_SYNC`)
- **Épica:** `EP-04` · **Responsable (`A`):** Angel · **Requisitos:** `RF09`, `RF-013`, `RF-016`, `RNF01`, `RNF08` · **Pruebas:** `P03`, `P05`, `P07`, `D01`
- **Referencias:** `docs/SRS/03-requisitos-funcionales/B4-checkin-offline-resiliencia-y-sync.md`, `docs/SAD/02-flujos-offline-y-resiliencia.md`
- **Tareas:**
  - Integrar cámara `mobile_scanner` con validación defensiva del payload QR (`<= 512 bytes`, `v == 1`, `eventId` coincidente).
  - Ejecutar transacción SQLite `ISSUED → USED` + `checkin_sync_queue`, rechazar duplicados con hora `checkedInAt` previa (`D01`), mostrar contadores en vivo y sincronizar lote al volver a `ONLINE`.
- **Definition of Done:** Ciclo completo offline → cierre/reapertura → rechazo duplicado → reconexión y `SYNCED` verificado.

### `STG-16` · Compilar `stampgo.apk` standalone y validar instalación física (`P01`)
- **Épica:** `EP-05` · **Responsable (`A`):** Carlos · **Requisitos:** `RF01`, `RNF09`, `RNF11` · **Pruebas:** `P01`, `P04`
- **Referencias:** `docs/SAD/04-despliegue-observabilidad-y-seguridad.md`
- **Tareas:**
  - Configurar permisos de cámara en `AndroidManifest.xml`, icono de app e inyección `--dart-define=API_BASE_URL` apuntando al backend real sobre HTTPS.
  - Compilar `stampgo.apk` (`flutter build apk --release` / `flutter-apk-builder`) e instalar en dispositivo Android físico sin IDE.
- **Definition of Done:** `stampgo.apk` instalada y ejecutando `P01` y `P04` en teléfono real.

### `STG-17` · Ejecutar y documentar evidencias `P01`–`P06` y `D03`
- **Épica:** `EP-05` · **Responsable (`A`):** Paulo · **Requisitos:** `RF01`–`RF12`, `RNF01`, `RNF02`, `RNF11` · **Pruebas:** `P01`–`P06`, `D03`
- **Referencias:** `docs/SRS/05-plan-de-pruebas.md`
- **Tareas:**
  - Ejecutar en Android físico `P01`–`P06` y `D03` y registrar capturas, logs sanitizados (`RNF10`) y pasos reproducibles en `docs/evidencias/`.
- **Definition of Done:** Evidencias auditables en `docs/evidencias/` cubriendo `P01`–`P06` y `D03`.

### `STG-18` · Ejecutar y documentar evidencias `P07`–`P10`, `D01` y `D02`
- **Épica:** `EP-05` · **Responsable (`A`):** Angel · **Requisitos:** `RF04`, `RF08`–`RF11`, `RNF02`, `RNF08` · **Pruebas:** `P07`–`P10`, `D01`, `D02`
- **Referencias:** `docs/SRS/05-plan-de-pruebas.md`
- **Tareas:**
  - Ejecutar en Android físico + Docker Compose `P07`–`P10` (incluyendo `docker compose stop/start stampgo-api`), `D01` y `D02`, guardando consultas PostgreSQL y logs en `docs/evidencias/`.
- **Definition of Done:** Evidencias reproducibles de convergencia `PENDING_SYNC → SYNCED`, fallo remoto y recuperación sin reinstalar.

### `STG-19` · Redactar `README.md` (14 puntos) y publicar Release `v1.0.0` con APK
- **Épica:** `EP-05` · **Responsable (`A`):** Carlos · **Requisitos:** `RNF09`, `RNF10` · **Pruebas:** `P01`–`P10`
- **Referencias:** `docs/SRS/06-entregables-y-rubrica.md`
- **Tareas:**
  - Redactar `README.md` raíz cubriendo los 14 puntos obligatorios de `INDICACIONES-RETO/parte4.md`.
  - Publicar tag/Release `v1.0.0` en GitHub adjuntando `stampgo.apk`.
- **Definition of Done:** Enlace público directo de descarga de `stampgo.apk` operativo en ventana incógnito.

### `STG-20` · Grabar video (5–8 min, 3 voces) y generar PDF único de entrega
- **Épica:** `EP-05` · **Responsable (`A`):** Carlos (`R`: Paulo, Angel) · **Requisitos:** `RF01`–`RF12`, `RNF01`–`RNF11` · **Pruebas:** `P01`–`P10`, `D01`–`D03`
- **Referencias:** `docs/SRS/06-entregables-y-rubrica.md`, `INDICACIONES-RETO/parte4.md`, `INDICACIONES-RETO/parte5.md`
- **Tareas:**
  - Grabar demostración en vivo (5–8 min) cubriendo los 13 puntos obligatorios con participación de Carlos, Paulo y Angel.
  - Generar `GrupoXX_BeyondTheBrowser.pdf` con los 9 puntos exigidos y verificar todos los enlaces en ventana de navegación privada.
- **Definition of Done:** Video público/no listado y PDF único validados sin solicitar permisos de acceso.
